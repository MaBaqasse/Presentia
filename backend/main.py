from fastapi import FastAPI

from comptes import router as comptes_router
from notifications import router as notifications_router
from routes_visage import router
from routes_vocal import router as vocal_router

app = FastAPI(title="Présentia")
app.include_router(router)
app.include_router(comptes_router)
app.include_router(vocal_router)
app.include_router(notifications_router)
