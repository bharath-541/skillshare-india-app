from fastapi import APIRouter

from ..controllers import community_controller as controller

router = APIRouter(tags=["Community"])
router.add_api_route("/api/projects", controller.submit, methods=["POST"], status_code=201)
router.add_api_route("/api/projects/{project_id}/like", controller.like, methods=["PUT"])
router.add_api_route(
    "/api/projects/{project_id}/like",
    controller.unlike,
    methods=["DELETE"],
    status_code=204,
)
router.add_api_route(
    "/api/projects/{project_id}/comments",
    controller.comment,
    methods=["POST"],
    status_code=201,
)

router.add_api_route("/api/projects/{project_id}/image", controller.project_image, methods=["GET"])
