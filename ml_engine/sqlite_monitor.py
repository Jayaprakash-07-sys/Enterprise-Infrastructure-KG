import sqlite3
import time
import os
from datetime import datetime


class SQLiteMonitor:

    def __init__(self, database_path="datasets/monitoring.db"):
        self.database_path = database_path

        os.makedirs(
            os.path.dirname(database_path),
            exist_ok=True
        )

        self.connection = sqlite3.connect(
            database_path
        )

        self.create_tables()

    def create_tables(self):

        cursor = self.connection.cursor()

        cursor.execute("""
            CREATE TABLE IF NOT EXISTS monitoring_data (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                timestamp TEXT,
                query_name TEXT,
                execution_time REAL,
                status TEXT,
                error_message TEXT
            )
        """)

        self.connection.commit()

    def execute_query(self, query, parameters=(), query_name="SQL Query"):

        start_time = time.perf_counter()

        status = "SUCCESS"
        error_message = None

        try:
            cursor = self.connection.cursor()
            cursor.execute(query, parameters)
            self.connection.commit()

        except sqlite3.Error as error:

            status = "ERROR"
            error_message = str(error)

            self.connection.rollback()

        execution_time = (
            time.perf_counter() - start_time
        ) * 1000

        self.save_metrics(
            query_name,
            execution_time,
            status,
            error_message
        )

        return {
            "query_name": query_name,
            "execution_time": round(execution_time, 3),
            "status": status,
            "error_message": error_message
        }

    def save_metrics(
        self,
        query_name,
        execution_time,
        status,
        error_message
    ):

        cursor = self.connection.cursor()

        cursor.execute("""
            INSERT INTO monitoring_data (
                timestamp,
                query_name,
                execution_time,
                status,
                error_message
            )
            VALUES (?, ?, ?, ?, ?)
        """, (
            datetime.now().isoformat(),
            query_name,
            execution_time,
            status,
            error_message
        ))

        self.connection.commit()

    def get_database_metrics(self):

        cursor = self.connection.cursor()

        cursor.execute("""
            SELECT
                COUNT(*),
                AVG(execution_time),
                SUM(CASE WHEN status = 'ERROR' THEN 1 ELSE 0 END)
            FROM monitoring_data
        """)

        total, average_time, errors = cursor.fetchone()

        return {
            "total_queries": total or 0,
            "average_response_time": round(
                average_time or 0, 3
            ),
            "error_count": errors or 0
        }

    def close(self):
        self.connection.close()


if __name__ == "__main__":

    monitor = SQLiteMonitor()

    monitor.execute_query("""
        CREATE TABLE IF NOT EXISTS test_users (
            id INTEGER PRIMARY KEY,
            name TEXT
        )
    """, query_name="Create Users Table")

    monitor.execute_query(
        "INSERT INTO test_users (name) VALUES (?)",
        ("Test User",),
        query_name="Insert User"
    )

    monitor.execute_query(
        "SELECT * FROM test_users",
        query_name="Fetch Users"
    )

    metrics = monitor.get_database_metrics()

    print("\n===== SQLITE DATABASE MONITOR =====")
    print("Total Queries:", metrics["total_queries"])
    print("Average Response Time:",
          metrics["average_response_time"], "ms")
    print("Database Errors:", metrics["error_count"])

    monitor.close()