from fastapi import APIRouter

from ..controllers import membership_controller as controller

router = APIRouter(tags=["Membership"])
router.add_api_route("/api/membership/trial", controller.trial, methods=["POST"])
router.add_api_route("/api/team/members", controller.add_member, methods=["POST"], status_code=201)
router.add_api_route(
    "/api/team/members/{email}",
    controller.remove_member,
    methods=["DELETE"],
    status_code=204,
)
