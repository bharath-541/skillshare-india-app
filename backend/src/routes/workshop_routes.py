from fastapi import APIRouter

from ..controllers import workshop_controller as controller

router = APIRouter(tags=["Workshop"])
router.add_api_route("/api/workshops/{workshop_id}/booking", controller.book, methods=["PUT"])
router.add_api_route(
    "/api/workshops/{workshop_id}/booking",
    controller.cancel_booking,
    methods=["DELETE"],
    status_code=204,
)
