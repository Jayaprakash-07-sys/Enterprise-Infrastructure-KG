import sys
import sqlite3
from pathlib import Path

from fastapi import FastAPI, HTTPException, Depends
from fastapi.security import OAuth2PasswordRequestForm
from pydantic import BaseModel, Field

PROJECT_ROOT = Path(__file__).resolve().parent.parent
ML_ENGINE_PATH = PROJECT_ROOT / "ml_engine"

if str(ML_ENGINE_PATH) not in sys.path:
    sys.path.insert(0, str(ML_ENGINE_PATH))

from telemetry_api import agent

from .security import (
    get_database,
    hash_password,
    verify_password,
    create_access_token,
    get_current_user
)

from aws_integration import (
    check_aws_connection,
    get_cloudwatch_alarms,
    get_ec2_instances
)


app = FastAPI(
    title="Enterprise Infrastructure Knowledge Graph API",
    description="Secure API for infrastructure monitoring and intelligent troubleshooting",
    version="1.0.0"
)


class RegisterRequest(BaseModel):
    email: str = Field(min_length=5, max_length=254)
    password: str = Field(min_length=12, max_length=128)


@app.get("/")
def home():
    return {
        "project": "Enterprise Infrastructure Knowledge Graph",
        "status": "running"
    }


@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "service": "cloud_backend"
    }
@app.get("/api/me")
def get_my_account(
    current_user: dict = Depends(get_current_user)
):
    return {
        "authenticated": True,
        "user": current_user
    }


@app.post("/api/register")
def register_user(data: RegisterRequest):
    email = data.email.strip().lower()

    if "@" not in email or "." not in email.split("@")[-1]:
        raise HTTPException(
            status_code=400,
            detail="Please provide a valid email address"
        )

    password_hash = hash_password(data.password)

    try:
        with get_database() as connection:
            connection.execute(
                """
                INSERT INTO users (email, password_hash, created_at)
                VALUES (?, ?, datetime('now'))
                """,
                (email, password_hash)
            )

    except sqlite3.IntegrityError:
        raise HTTPException(
            status_code=409,
            detail="An account with this email already exists"
        )

    return {"message": "Account created successfully"}


@app.post("/api/login")
def login_user(
    form_data: OAuth2PasswordRequestForm = Depends()
):
    email = form_data.username.strip().lower()

    with get_database() as connection:
        user = connection.execute(
            "SELECT email, password_hash FROM users WHERE email = ?",
            (email,)
        ).fetchone()

    if user is None or not verify_password(
        form_data.password,
        user["password_hash"]
    ):
        raise HTTPException(
            status_code=401,
            detail="Incorrect email or password",
            headers={"WWW-Authenticate": "Bearer"}
        )

    token = create_access_token(user["email"])

    return {
        "access_token": token,
        "token_type": "bearer"
    }


@app.get("/api/telemetry")
async def get_telemetry(
    current_user: dict = Depends(get_current_user)
):
    try:
        return agent.collect_system_metrics()
    except Exception as error:
        raise HTTPException(
            status_code=500,
            detail="Unable to collect infrastructure telemetry"
        ) from error


@app.get("/api/aws-status")
def get_aws_status(
    current_user: dict = Depends(get_current_user)
):
    try:
        return {
            "connection": check_aws_connection(),
            "cloudwatch": get_cloudwatch_alarms(),
            "ec2": get_ec2_instances()
        }
    except Exception:
        raise HTTPException(
            status_code=500,
            detail="Unable to retrieve AWS status"
        )