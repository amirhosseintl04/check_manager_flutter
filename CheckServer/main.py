import sqlite3
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from typing import List, Optional
from contextlib import contextmanager

# --- تنظیمات برنامه ---
app = FastAPI()
DB_FILE = "checks_database.db"

# --- مدل‌های داده (Pydantic) ---
class CheckBase(BaseModel):
    payee: str
    amount: float
    due_date: str  # e.g., "1403-08-17"
    description: Optional[str] = None

class Check(CheckBase):
    id: int

# مدل برای پاسخ حذف
class DeleteResponse(BaseModel):
    detail: str

# --- مدیریت دیتابیس ---
@contextmanager
def get_db_conn():
    conn = sqlite3.connect(DB_FILE)
    conn.row_factory = sqlite3.Row
    try:
        yield conn
    finally:
        conn.close()

def create_table_on_startup():
    with get_db_conn() as conn:
        conn.execute("""
        CREATE TABLE IF NOT EXISTS checks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            payee TEXT NOT NULL,
            amount REAL NOT NULL,
            due_date TEXT NOT NULL,
            description TEXT
        )
        """)
        conn.commit()

@app.on_event("startup")
def on_startup():
    create_table_on_startup()

# --- اندپوینت‌های API ---
@app.post("/checks/", response_model=Check)
def create_check(check: CheckBase):
    sql = "INSERT INTO checks (payee, amount, due_date, description) VALUES (?, ?, ?, ?)"
    with get_db_conn() as conn:
        cursor = conn.execute(sql, (check.payee, check.amount, check.due_date, check.description))
        conn.commit()
        new_id = cursor.lastrowid
        return Check(id=new_id, **check.dict())

@app.get("/checks/", response_model=List[Check])
def read_all_checks():
    with get_db_conn() as conn:
        rows = conn.execute("SELECT * FROM checks ORDER BY due_date ASC").fetchall()
        return [Check(**dict(row)) for row in rows]

@app.get("/checks/{check_id}", response_model=Check)
def read_one_check(check_id: int):
    with get_db_conn() as conn:
        row = conn.execute("SELECT * FROM checks WHERE id = ?", (check_id,)).fetchone()
        if row is None:
            raise HTTPException(status_code=404, detail="Check not found")
        return Check(**dict(row))

@app.put("/checks/{check_id}", response_model=Check)
def update_check(check_id: int, check: CheckBase):
    sql = "UPDATE checks SET payee = ?, amount = ?, due_date = ?, description = ? WHERE id = ?"
    with get_db_conn() as conn:
        conn.execute(sql, (check.payee, check.amount, check.due_date, check.description, check_id))
        conn.commit()
        if conn.changes() == 0:
            raise HTTPException(status_code=404, detail="Check not found")
        return Check(id=check_id, **check.dict())

@app.delete("/checks/{check_id}", response_model=DeleteResponse)
def delete_check(check_id: int):
    with get_db_conn() as conn:
        conn.execute("DELETE FROM checks WHERE id = ?", (check_id,))
        conn.commit()
        if conn.changes() == 0:
            raise HTTPException(status_code=404, detail="Check not found")
        return DeleteResponse(detail="Check deleted successfully")

@app.get("/")
def read_root():
    return {"message": "Check Management API is running!"}
