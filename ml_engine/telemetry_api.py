import json
import psutil
import platform
import socket
import time
import sqlite3

from pathlib import Path
from datetime import datetime
from http.server import BaseHTTPRequestHandler, HTTPServer

from sqlite_monitor import SQLiteMonitor
from aws_integration import (
    check_aws_connection,
    get_cloudwatch_alarms,
    get_ec2_instances
)

# Use the same SQLite database created by sqlite_monitor.py.
PROJECT_ROOT = Path(__file__).resolve().parent.parent

DATABASE_PATH = PROJECT_ROOT / "datasets" / "monitoring.db"


class LiveMonitorAgent:

    def __init__(self):
        self.server_id = socket.gethostname()

        self.previous_network = psutil.net_io_counters()
        self.previous_network_time = time.time()

        self.sqlite_monitor = SQLiteMonitor(
            database_path=str(DATABASE_PATH)
        )

    def collect_system_metrics(self):

        # CPU usage
        cpu_usage = psutil.cpu_percent(interval=1)

        # Memory usage
        memory_usage = psutil.virtual_memory().percent

        # Disk usage
        disk_usage = psutil.disk_usage('C:\\').percent

        # Network counters
        current_network = psutil.net_io_counters()
        current_time = time.time()

        elapsed_time = current_time - self.previous_network_time

        if elapsed_time > 0:

            network_in = (
                current_network.bytes_recv -
                self.previous_network.bytes_recv
            ) / elapsed_time

            network_out = (
                current_network.bytes_sent -
                self.previous_network.bytes_sent
            ) / elapsed_time

        else:
            network_in = 0
            network_out = 0

        self.previous_network = current_network
        self.previous_network_time = current_time

        # SQLite database metrics
        database_metrics = (
            self.sqlite_monitor.get_database_metrics()
        )

        total_queries = database_metrics["total_queries"]
        error_count = database_metrics["error_count"]

        error_rate = (
            error_count / total_queries
            if total_queries > 0
            else 0.0
        )

        # One persistent connection is maintained
        # by this SQLite monitoring module.
        db_connections = 1

        telemetry = {

            "server_id": self.server_id,

            "timestamp": datetime.now().isoformat(),

            "operating_system": platform.system(),

            "cpu_usage": round(cpu_usage, 2),

            "memory_usage": round(memory_usage, 2),

            "disk_usage": round(disk_usage, 2),

            "network_in": round(network_in, 2),

            "network_out": round(network_out, 2),

            "network_unit": "bytes_per_second",

            # SQLite metrics
            "response_time": database_metrics[
                "average_response_time"
            ],

            "db_connections": db_connections,

            "error_rate": round(error_rate, 4),

            "total_queries": total_queries,

            "db_error_count": error_count,

            "database_type": "SQLite"

        }

        return telemetry


agent = LiveMonitorAgent()


class TelemetryRequestHandler(BaseHTTPRequestHandler):

    def do_GET(self):
        if self.path == "/aws-status":

            try:
                aws_status = {
                    "aws_connection": check_aws_connection(),
                    "cloudwatch": get_cloudwatch_alarms(),
                    "ec2": get_ec2_instances()
                }

                response = json.dumps(
                    aws_status,
                    default=str
                ).encode("utf-8")

                self.send_response(200)

                self.send_header(
                    "Content-Type",
                    "application/json"
                )

                self.send_header(
                    "Access-Control-Allow-Origin",
                    "*"
                )

                self.send_header(
                    "Content-Length",
                    str(len(response))
                )

                self.end_headers()

                self.wfile.write(response)

            except Exception as error:

                error_response = json.dumps({
                    "error": str(error)
                }).encode("utf-8")

                self.send_response(500)

                self.send_header(
                    "Content-Type",
                    "application/json"
                )

                self.end_headers()

                self.wfile.write(error_response)

        elif self.path == "/telemetry":


            try:

                metrics = agent.collect_system_metrics()

                response = json.dumps(metrics).encode("utf-8")

                self.send_response(200)

                self.send_header(
                    "Content-Type",
                    "application/json"
                )

                self.send_header(
                    "Access-Control-Allow-Origin",
                    "*"
                )

                self.send_header(
                    "Content-Length",
                    str(len(response))
                )

                self.end_headers()

                self.wfile.write(response)

            except Exception as error:

                error_response = json.dumps({
                    "error": str(error)
                }).encode("utf-8")

                self.send_response(500)

                self.send_header(
                    "Content-Type",
                    "application/json"
                )

                self.end_headers()

                self.wfile.write(error_response)

        else:

            self.send_response(404)

            self.end_headers()

    def log_message(self, format, *args):

        print("API Request:", format % args)


if __name__ == "__main__":

    server = HTTPServer(
        ("0.0.0.0", 5000),
        TelemetryRequestHandler
    )

    print("===================================")
    print("LIVE TELEMETRY API STARTED")
    print("Server: http://localhost:5000")
    print("Endpoint: http://localhost:5000/telemetry")
    print("Monitoring CPU, Memory, Disk and Network")
    print("Monitoring SQLite Database Performance")
    print("===================================")

    try:

        server.serve_forever()

    except KeyboardInterrupt:

        print("\nTelemetry API stopped.")

    finally:

        server.server_close()
        agent.sqlite_monitor.close()