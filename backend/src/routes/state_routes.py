from fastapi import APIRouter

from ..controllers import state_controller as controller

router = APIRouter(tags=["State"])
router.add_api_route("/health", controller.health, methods=["GET"])
router.add_api_route("/api/state", controller.state, methods=["GET"])
