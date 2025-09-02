from fastapi import FastAPI

app = FastAPI(title="Mouadh FastAPI", version="1.0.0")

@app.get("/health")
def health():
    return {"status": "ok"}

@app.get("/")
def root():
    return {"hello": "mouadh.tech"}
