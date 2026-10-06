from fastapi import APIRouter, Depends

from ..controllers import auth_controller as controller
from ..middlewares.auth import auth_limit

router = APIRouter(tags=["Auth"])
router.add_api_route(
    "/api/auth/register",
    controller.register,
    methods=["POST"],
    status_code=201,
    dependencies=[Depends(auth_limit)],
)
router.add_api_route(
    "/api/auth/login",
    controller.login,
    methods=["POST"],
    dependencies=[Depends(auth_limit)],
)
router.add_api_route("/api/auth/logout", controller.logout, methods=["POST"], status_code=204)
