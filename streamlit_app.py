
import streamlit as st
import pandas as pd
import plotly.express as px
import psycopg2
import pymongo
import os
from dotenv import load_dotenv
from databricks import sql
from sentence_transformers import SentenceTransformer

# Load database credentials
load_dotenv()


# ==========================================
# DATABASE CONNECTIONS
# ==========================================

def get_postgres_connection():
    return psycopg2.connect(
        host=os.getenv("DB_HOST"),
        port=os.getenv("DB_PORT"),
        database=os.getenv("DB_NAME"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD")
    )


def get_databricks_connection():
    return sql.connect(
        server_hostname=os.getenv("DATABRICKS_SERVER_HOSTNAME"),
        http_path=os.getenv("DATABRICKS_HTTP_PATH"),
        access_token=os.getenv("DATABRICKS_TOKEN")
    )


def run_databricks_pipeline():
    dbx_conn = get_databricks_connection()
    cursor = dbx_conn.cursor()

    try:
        pipeline_path = os.path.join(
            os.path.dirname(os.path.abspath(__file__)),
            "databricks_pipeline.sql"
        )

        with open(pipeline_path, "r", encoding="utf-8") as file:
            pipeline_sql = file.read()

        statements = [
            statement.strip()
            for statement in pipeline_sql.split(";")
            if statement.strip()
        ]

        for statement in statements:
            cursor.execute(statement)

        return len(statements)

    finally:
        cursor.close()
        dbx_conn.close()


def get_mongodb_connection():
    client = pymongo.MongoClient(
        os.getenv("MONGODB_URI"),
        serverSelectionTimeoutMS=10000
    )
    client.admin.command("ping")
    return client


def sync_feedback_to_postgres():
    client = get_mongodb_connection()
    conn = get_postgres_connection()

    try:
        db = client["course_enrolment"]
        feedback_collection = db["course_feedback"]

        courses = feedback_collection.find(
            {},
            {"_id": 1, "reviews": 1, "helpful_votes": 1}
        )

        cursor = conn.cursor()

        for course in courses:
            reviews = course.get("reviews", [])

            ratings = [
                review["rating"]
                for review in reviews
                if isinstance(review.get("rating"), (int, float))
            ]

            review_count = len(reviews)

            avg_rating = (
                round(sum(ratings) / len(ratings), 2)
                if ratings else None
            )

            helpful_votes = int(course.get("helpful_votes", 0) or 0)

            cursor.execute("""
                INSERT INTO registrar.course_feedback_summary
                    (course_id, review_count, avg_rating, helpful_votes)
                VALUES (%s, %s, %s, %s)
                ON CONFLICT (course_id) DO UPDATE
                SET
                    review_count = EXCLUDED.review_count,
                    avg_rating = EXCLUDED.avg_rating,
                    helpful_votes = EXCLUDED.helpful_votes,
                    synced_at = now()
            """, (
                int(course["_id"]),
                review_count,
                avg_rating,
                helpful_votes
            ))

        conn.commit()
        cursor.close()

        return len(list(feedback_collection.find({}, {"_id": 1})))

    except Exception:
        conn.rollback()
        raise

    finally:
        conn.close()
        client.close()



# ==========================================
# SEMANTIC SEARCH
# ==========================================

@st.cache_resource
def load_embedding_model():
    return SentenceTransformer(
        "sentence-transformers/all-MiniLM-L6-v2"
    )


def semantic_search(search_text, source_type="All Sources", limit=5):
    model = load_embedding_model()
    embedding = model.encode(search_text).tolist()

    conn = get_postgres_connection()
    cursor = None

    try:
        cursor = conn.cursor()

        query = """
            SELECT
                e.course_id,
                c.course_code,
                c.title AS course_name,
                e.source_type,
                e.source_text,
                1 - (e.embedding <=> %s::vector) AS similarity
            FROM registrar.course_embeddings e
            JOIN registrar.course c
                ON e.course_id = c.course_id
            WHERE e.embedding IS NOT NULL
        """

        params = [str(embedding)]

        if source_type != "All Sources":
            query += " AND e.source_type = %s"
            params.append(source_type)

        query += """
            ORDER BY e.embedding <=> %s::vector
            LIMIT %s
        """

        params.extend([str(embedding), limit])

        cursor.execute(query, tuple(params))
        results = cursor.fetchall()

        return pd.DataFrame(results, columns=[
            "Course ID",
            "Course Code",
            "Course Name",
            "Source Type",
            "Description",
            "Similarity"
        ])

    finally:
        if cursor is not None:
            cursor.close()
        conn.close()


# ==========================================
# PAGE CONFIGURATION
# ==========================================

st.set_page_config(
    page_title="University Enrolment Dashboard",
    layout="wide"
)


# ==========================================
# DASHBOARD TITLE
# ==========================================

st.title("🎓 University Course Enrolment Dashboard")

st.markdown("""
Welcome to the University Course Enrolment Management System.

This dashboard brings together operational, analytical,
feedback and semantic search information.
""")

# Dashboard navigation
tab1, tab2, tab3, tab4 = st.tabs([
    "PostgreSQL",
    "Databricks",
    "MongoDB",
    "Semantic Search"
])


# ==========================================
# POSTGRESQL TAB
# ==========================================

with tab1:
    st.header("Operational Database")

    conn = None

    try:
        conn = get_postgres_connection()
        st.success("Connected to PostgreSQL successfully!")

        # Load enrolment data first
        enrollments = pd.read_sql_query(
            "SELECT * FROM registrar.enrollment ORDER BY enrollment_id",
            conn
        )

        registrations = pd.read_sql_query(
            "SELECT * FROM dept_office.registration ORDER BY registration_id",
            conn
        )

        # Source System Filter
        st.subheader("Enrolment Source Filter")

        source_choice = st.selectbox(
            "Choose enrolment source",
            [
                "Combined",
                "Registrar Only",
                "Department Office Only"
            ]
        )

        if source_choice == "Registrar Only":
            st.write("Registrar Enrolments")
            st.dataframe(enrollments, use_container_width=True)

        elif source_choice == "Department Office Only":
            st.write("Department Office Registrations")
            st.dataframe(registrations, use_container_width=True)

        else:
            st.write("Registrar Enrolments")
            st.dataframe(enrollments, use_container_width=True)

            st.write("Department Office Registrations")
            st.dataframe(registrations, use_container_width=True)

        # Registrar Students
        st.subheader("Registrar Students")

        students = pd.read_sql_query(
            "SELECT * FROM registrar.student ORDER BY student_id",
            conn
        )

        st.metric("Total Students", len(students))
        st.dataframe(students, use_container_width=True)

        # Registrar Courses
        st.subheader("Registrar Courses")

        courses = pd.read_sql_query(
            "SELECT * FROM registrar.course ORDER BY course_id",
            conn
        )

        st.metric("Total Courses", len(courses))
        st.dataframe(courses, use_container_width=True)

        # Registrar Sections
        st.subheader("Registrar Sections")

        sections = pd.read_sql_query(
            "SELECT * FROM registrar.section ORDER BY section_id",
            conn
        )

        st.metric("Total Sections", len(sections))
        st.dataframe(sections, use_container_width=True)

        # Registrar Enrolments
        st.subheader("Registrar Enrolments")

        st.metric("Total Enrolments", len(enrollments))
        st.dataframe(enrollments, use_container_width=True)

        # Department Office Learners
        st.subheader("Department Office Learners")

        learners = pd.read_sql_query(
            "SELECT * FROM dept_office.learner ORDER BY learner_id",
            conn
        )

        st.metric("Total Learners", len(learners))
        st.dataframe(learners, use_container_width=True)

        # Department Office Class Offerings
        st.subheader("Department Office Class Offerings")

        offerings = pd.read_sql_query(
            "SELECT * FROM dept_office.class_offering ORDER BY offering_id",
            conn
        )

        st.metric("Total Class Offerings", len(offerings))
        st.dataframe(offerings, use_container_width=True)

        # Department Office Registrations
        st.subheader("Department Office Registrations")

        st.metric("Total Registrations", len(registrations))
        st.dataframe(registrations, use_container_width=True)

    except Exception as e:
        st.error(f"PostgreSQL connection error: {e}")

    finally:
        if conn is not None:
            conn.close()


# ==========================================
# DATABRICKS TAB
# ==========================================

with tab2:
    st.header("Analytical Data Warehouse")

    st.subheader("Data Pipeline")

    if st.button("Sync Now", type="primary"):
        try:
            with st.spinner("Running Databricks ETL pipeline..."):
                total = run_databricks_pipeline()

            st.success(
                f"Pipeline completed successfully! {total} SQL statements executed."
            )

        except Exception as e:
            st.error(f"Pipeline failed: {e}")

    dbx_conn = None
    cursor = None

    try:
        dbx_conn = get_databricks_connection()
        st.success("Connected to Databricks successfully!")

        cursor = dbx_conn.cursor()

        # Student Dimension
        st.subheader("Student Dimension")

        cursor.execute("""
            SELECT *
            FROM workspace.gold.dim_student
            LIMIT 100
        """)

        rows = cursor.fetchall()
        columns = [column[0] for column in cursor.description]
        students_df = pd.DataFrame(rows, columns=columns)

        st.metric("Total Students", len(students_df))
        st.dataframe(students_df, use_container_width=True)

        # Course Dimension
        st.subheader("Course Dimension")

        cursor.execute("""
            SELECT *
            FROM workspace.gold.dim_course
        """)

        rows = cursor.fetchall()
        columns = [column[0] for column in cursor.description]
        courses_df = pd.DataFrame(rows, columns=columns)

        st.metric("Total Courses", len(courses_df))
        st.dataframe(courses_df, use_container_width=True)

        # Section Dimension
        st.subheader("Section Dimension")

        cursor.execute("""
            SELECT *
            FROM workspace.gold.dim_section
        """)

        rows = cursor.fetchall()
        columns = [column[0] for column in cursor.description]
        sections_df = pd.DataFrame(rows, columns=columns)

        st.metric("Total Sections", len(sections_df))
        st.dataframe(sections_df, use_container_width=True)

        # Date Dimension
        st.subheader("Date Dimension")

        cursor.execute("""
            SELECT *
            FROM workspace.gold.dim_date
        """)

        rows = cursor.fetchall()
        columns = [column[0] for column in cursor.description]
        dates_df = pd.DataFrame(rows, columns=columns)

        st.metric("Total Dates", len(dates_df))
        st.dataframe(dates_df, use_container_width=True)

        # Source System Dimension
        st.subheader("Source System Dimension")

        cursor.execute("""
            SELECT *
            FROM workspace.gold.dim_source_system
        """)

        rows = cursor.fetchall()
        columns = [column[0] for column in cursor.description]
        source_df = pd.DataFrame(rows, columns=columns)

        st.metric("Total Source Systems", len(source_df))
        st.dataframe(source_df, use_container_width=True)

        # Fact Enrollment
        st.subheader("Fact Enrollment")

        cursor.execute("""
            SELECT *
            FROM workspace.gold.fact_enrollment
        """)

        rows = cursor.fetchall()
        columns = [column[0] for column in cursor.description]
        fact_df = pd.DataFrame(rows, columns=columns)

        st.metric("Total Enrolments", len(fact_df))
        st.dataframe(fact_df, use_container_width=True)

        # Enrolments by Course Chart
        st.subheader("Enrolments by Course")

        if not fact_df.empty and not courses_df.empty:
            chart_data = fact_df.merge(
                courses_df,
                on="course_key"
            )

            st.bar_chart(
                chart_data.groupby("course_code").size()
            )
        else:
            st.info("There is no enrolment data to display.")

    except Exception as e:
        st.error(f"Databricks connection error: {e}")

    finally:
        if cursor is not None:
            cursor.close()

        if dbx_conn is not None:
            dbx_conn.close()


# ==========================================
# MONGODB TAB
# ==========================================

with tab3:
    st.header("Course Feedback")

    client = None
    feedback = []
    db = None

    try:
        client = get_mongodb_connection()
        db = client["course_enrolment"]

        st.success("Connected to MongoDB successfully!")


        # Synchronize MongoDB Feedback to PostgreSQL
        st.subheader("Feedback Synchronization")

        if st.button("Sync Feedback to PostgreSQL"):
            try:
                with st.spinner("Synchronizing feedback..."):
                    synced_count = sync_feedback_to_postgres()

                st.success(
                    f"Successfully synchronized {synced_count} course records to PostgreSQL!"
                )

            except Exception as e:
                st.error(f"Feedback synchronization failed: {e}")


        # Course Feedback
        st.subheader("Course Feedback")

        feedback = list(
            db.course_feedback.find().sort("_id", 1)
        )

        st.metric("Total Course Documents", len(feedback))

        if feedback:
            feedback_df = pd.DataFrame(feedback)

            st.dataframe(
                feedback_df,
                use_container_width=True
            )

            # Reviews and Ratings
            st.subheader("Student Reviews")

            review_rows = []

            for course in feedback:
                for review in course.get("reviews", []):
                    review_rows.append({
                        "Course": course.get("title"),
                        "Student ID": review.get("student_id"),
                        "Rating": review.get("rating"),
                        "Comment": review.get("comment")
                    })

            if review_rows:
                reviews_df = pd.DataFrame(review_rows)

                st.dataframe(
                    reviews_df,
                    use_container_width=True
                )

                # Average Course Ratings
                st.subheader("Average Course Ratings")

                rating_chart = (
                    reviews_df.groupby("Course")["Rating"]
                    .mean()
                    .reset_index()
                )

                fig = px.bar(
                    rating_chart,
                    x="Course",
                    y="Rating",
                    title="Average Rating by Course",
                    range_y=[0, 5]
                )

                st.plotly_chart(
                    fig,
                    use_container_width=True
                )

                # Helpful Votes by Course
                st.subheader("Helpful Votes by Course")

                votes_df = pd.DataFrame([
                    {
                        "Course": doc.get("title", "Unknown"),
                        "Helpful Votes": doc.get("helpful_votes", 0)
                    }
                    for doc in feedback
                ])

                votes_chart = px.bar(
                    votes_df,
                    x="Course",
                    y="Helpful Votes",
                    title="Helpful Votes by Course"
                )

                st.plotly_chart(
                    votes_chart,
                    use_container_width=True
                )

            else:
                st.info("No student reviews have been submitted yet.")

        else:
            st.info("No course feedback documents were found.")

        # Discussion Threads
        st.subheader("Discussion Threads")

        threads = list(db.discussion_threads.find())

        st.metric("Total Discussion Threads", len(threads))

        if threads:
            st.dataframe(
                pd.DataFrame(threads),
                use_container_width=True
            )
        else:
            st.info("No discussion threads were found.")

        # Student Review Submission
        st.subheader("Submit a Course Review")

        if feedback:
            course_options = {
                course["title"]: course["_id"]
                for course in feedback
            }

            with st.form("review_form"):
                selected_course = st.selectbox(
                    "Select Course",
                    list(course_options.keys())
                )

                student_id = st.number_input(
                    "Student ID",
                    min_value=1,
                    step=1
                )

                rating = st.slider(
                    "Rating",
                    min_value=1,
                    max_value=5,
                    value=5
                )

                comment = st.text_area("Your Review")

                submitted = st.form_submit_button("Submit Review")

                if submitted:
                    if comment.strip():
                        db.course_feedback.update_one(
                            {"_id": course_options[selected_course]},
                            {
                                "$push": {
                                    "reviews": {
                                        "student_id": int(student_id),
                                        "rating": rating,
                                        "comment": comment.strip()
                                    }
                                }
                            }
                        )

                        st.success("Review submitted successfully!")
                        st.rerun()

                    else:
                        st.warning("Please enter a review.")

        else:
            st.info(
                "A review cannot be submitted because no courses were found."
            )

    except Exception as e:
        st.error(f"MongoDB connection error: {e}")

    finally:
        if client is not None:
            client.close()


# ==========================================
# SEMANTIC SEARCH TAB
# ==========================================

with tab4:
    st.header("Course Semantic Search")

    st.write("""
    Search for courses using natural language.
    Results are ranked by semantic similarity using pgvector.
    """)

    search_text = st.text_input(
        "Enter your search",
        placeholder="e.g. Learning SQL and database design"
    )

    source_type = st.selectbox(
        "Filter by source",
        [
            "All Sources",
            "course_description",
            "student_feedback"
        ]
    )

    if st.button("Search Courses"):
        if search_text.strip():
            with st.spinner("Searching for similar courses..."):
                try:
                    results = semantic_search(
                        search_text,
                        source_type=source_type
                    )

                    if not results.empty:
                        st.success("Search completed!")

                        results["Similarity"] = (
                            results["Similarity"] * 100
                        ).round(2)

                        st.dataframe(
                            results,
                            use_container_width=True
                        )

                    else:
                        st.warning("No matching courses found.")

                except Exception as e:
                    st.error(f"Semantic search error: {e}")

        else:
            st.warning("Please enter a search phrase.")
