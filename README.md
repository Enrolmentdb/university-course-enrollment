# University Course Enrolment Management System

## 1. Project Overview

This project develops a University Course Enrolment Management System using multiple cloud database technologies.

The system integrates PostgreSQL, Databricks, MongoDB and pgvector through a central Streamlit dashboard.

## 2. Technologies Used

- Supabase PostgreSQL
- Databricks
- MongoDB Atlas
- pgvector
- Python
- Streamlit

## 3. Project Structure

- 01_PostgreSQL: Operational database SQL scripts.
- 02_Databricks: Data warehouse and ETL pipeline scripts.
- 03_MongoDB: Course feedback, discussion and indexing scripts.
- 04_pgvector: Embedding generation and semantic search.
- 05_Streamlit: Dashboard application.
- 06_Documentation: Project report and configuration notes.

## 4. Dashboard Features

- PostgreSQL operational data from two schemas.
- Databricks analytical dashboard and visualisations.
- MongoDB course reviews and discussion data.
- Course semantic search using pgvector.
- Course review submission.

## 5. Running the Application

1. Install Python.
2. Install the required dependencies using pip install -r requirements.txt.
3. Configure the required database connection settings.
4. Run the application using:

streamlit run 05_Streamlit/streamlit_app.py

## 6. Database Configuration

Refer to configuration_notes.txt on Moodle for database access and configuration instructions.

## 7. Project Report

The completed project report is as  PDF file.
