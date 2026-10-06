from fastapi import APIRouter

from ..controllers import creator_controller as controller

router = APIRouter(tags=["Creator"])
router.add_api_route("/api/teacher/courses", controller.draft, methods=["POST"], status_code=201)
router.add_api_route("/api/teacher/courses/{course_id}", controller.edit_draft, methods=["PUT"])
router.add_api_route(
    "/api/teacher/courses/{course_id}/publish", controller.publish, methods=["POST"]
)
router.add_api_route("/api/teacher/analytics", controller.analytics, methods=["GET"])

router.add_api_route("/api/teacher/courses/{course_id}", controller.read_draft, methods=["GET"])
