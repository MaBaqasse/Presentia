from fastapi import FastAPI

from comptes import router as comptes_router
from routes_visage import router

app = FastAPI(title="Présentia")
app.include_router(router)
app.include_router(comptes_router)