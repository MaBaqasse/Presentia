from fastapi import FastAPI

from routes_visage import router

app = FastAPI(title="Présentia")
app.include_router(router)