import os
import psycopg2
from dotenv import load_dotenv
from sentence_transformers import SentenceTransformer

# ==========================================
# 1. CONNECT TO SUPABASE
# ==========================================

load_dotenv()

try:
    connection = psycopg2.connect(
        host=os.getenv("DB_HOST"),
        port=os.getenv("DB_PORT"),
        database=os.getenv("DB_NAME"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        sslmode="require"
    )

    print("Successfully connected to Supabase!")

    cursor = connection.cursor()
    cursor.execute("SELECT current_database();")
    print("Database:", cursor.fetchone()[0])

except Exception as error:
    print("Connection failed:", error)
    raise


# ==========================================
# 2. LOAD THE EMBEDDING MODEL
# ==========================================

model = SentenceTransformer("sentence-transformers/all-MiniLM-L6-v2")

print("\nEmbedding model loaded successfully!")


# ==========================================
# 3. EXTRACT COURSES AND MONGODB FEEDBACK
# ==========================================

cursor.execute("""
    SELECT
        c.course_id,
        c.course_code,
        c.title,
        c.description,
        f.review_count,
        f.avg_rating,
        f.helpful_votes
    FROM registrar.course c
    JOIN registrar.course_feedback_summary f
        ON c.course_id = f.course_id
    ORDER BY c.course_id;
""")

courses = cursor.fetchall()

print("\nCourses extracted:", len(courses))


# ==========================================
# 4. GENERATE AND STORE EMBEDDINGS
# ==========================================

print("\nGenerating and saving embeddings...")

for course in courses:

    (
        course_id,
        course_code,
        title,
        description,
        review_count,
        avg_rating,
        helpful_votes
    ) = course

    # Course description embedding
    course_text = f"{title}. {description}"

    course_embedding = model.encode(course_text)

    # Store course embedding
    cursor.execute("""
        INSERT INTO registrar.course_embeddings
        (course_id, source_type, source_text, embedding)
        VALUES (%s, %s, %s, %s::vector)
        ON CONFLICT (course_id, source_type)
        DO UPDATE SET
            source_text = EXCLUDED.source_text,
            embedding = EXCLUDED.embedding,
            created_at = NOW();
    """, (
        course_id,
        "course_description",
        course_text,
        str(course_embedding.tolist())
    ))

    # MongoDB student feedback summary embedding
    feedback_text = (
        f"{title}. Student feedback: "
        f"{review_count} reviews, "
        f"average rating {avg_rating} out of 5, "
        f"{helpful_votes} helpful votes."
    )

    feedback_embedding = model.encode(feedback_text)

    # Store feedback embedding
    cursor.execute("""
        INSERT INTO registrar.course_embeddings
        (course_id, source_type, source_text, embedding)
        VALUES (%s, %s, %s, %s::vector)
        ON CONFLICT (course_id, source_type)
        DO UPDATE SET
            source_text = EXCLUDED.source_text,
            embedding = EXCLUDED.embedding,
            created_at = NOW();
    """, (
        course_id,
        "student_feedback",
        feedback_text,
        str(feedback_embedding.tolist())
    ))

    print(
        course_code,
        "- Course:", len(course_embedding),
        "- Feedback:", len(feedback_embedding)
    )

connection.commit()

print("\nAll course and feedback embeddings saved successfully!")


# ==========================================
# 5. TEST SIMILARITY SEARCH
# ==========================================

print("\nTesting similarity search...")

search_text = "Learning SQL and database design"

search_embedding = model.encode(search_text)

cursor.execute("""
    SELECT
        c.course_code,
        c.title,
        e.source_type,
        e.source_text,
        e.embedding <=> %s::vector AS distance
    FROM registrar.course_embeddings e
    JOIN registrar.course c
        ON e.course_id = c.course_id
    ORDER BY distance
    LIMIT 5;
""", (str(search_embedding.tolist()),))

results = cursor.fetchall()

print("\nMost similar results:")

for result in results:
    print(result)


# ==========================================
# 6. VALIDATE EMBEDDINGS
# ==========================================

print("\nValidating stored embeddings...")

cursor.execute("""
    SELECT
        source_type,
        COUNT(*) AS total_records,
        MIN(vector_dims(embedding)) AS min_dimensions,
        MAX(vector_dims(embedding)) AS max_dimensions
    FROM registrar.course_embeddings
    GROUP BY source_type
    ORDER BY source_type;
""")

validation = cursor.fetchall()

for row in validation:
    print(row)


# ==========================================
# 7. CLOSE CONNECTION
# ==========================================

cursor.close()
connection.close()

print("\nPGVECTOR PIPELINE COMPLETED SUCCESSFULLY!")
