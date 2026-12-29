import psutil
import platform
import socket
import time
import json
from datetime import datetime


class LiveMonitorAgent:

    def __init__(self):
        self.server_id = socket.gethostname()

    def collect_system_metrics(self):

        # CPU usage
        cpu_usage = psutil.cpu_percent(interval=1)

        # Memory usage
        memory_usage = psutil.virtual_memory().percent

        # Disk usage
        disk_usage = psutil.disk_usage('/').percent

        # Prepare telemetry data
        telemetry = {
            "server_id": self.server_id,
            "timestamp": datetime.now().isoformat(),
            "operating_system": platform.system(),
            "cpu_usage": cpu_usage,
            "memory_usage": memory_usage,
            "disk_usage": disk_usage
        }

        return telemetry

    def display_metrics(self):

        print("\n========== LIVE SYSTEM MONITOR ==========")

        while True:

            metrics = self.collect_system_metrics()

            print(json.dumps(metrics, indent=4))

            print("=========================================")

            time.sleep(3)


if __name__ == "__main__":

    agent = LiveMonitorAgent()

    agent.display_metrics()