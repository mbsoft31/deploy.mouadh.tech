from fastapi import FastAPI

app = FastAPI(title="FastAPI @ mouadh.tech")

@app.get("/")
def read_root():
    return {"status": "ok", "message": "Hello from FastAPI at mouadh.tech!"}

@app.get("/health")
def health():
    return {"ok": True}
