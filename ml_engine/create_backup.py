import os
import shutil
from datetime import datetime

# Files to back up
files_to_backup = [
    "alert_management.py",
    "autoencoder_model.py",
    "mahalanobis_detection.py"
]

# Create backup directory
backup_folder = "backup"

os.makedirs(backup_folder, exist_ok=True)

print("\nCREATING PROJECT BACKUP")
print("--------------------------------")

# Copy each file
for file in files_to_backup:

    if os.path.exists(file):

        shutil.copy2(file, backup_folder)

        print("Backed up:", file)

    else:
        print("WARNING: File not found:", file)

print("\nBackup completed!")
print("Backup location:", os.path.abspath(backup_folder))
