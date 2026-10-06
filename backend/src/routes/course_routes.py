from fastapi import APIRouter

from ..controllers import course_controller as controller

router = APIRouter(tags=["Course"])
router.add_api_route("/api/courses", controller.catalog, methods=["GET"])
router.add_api_route("/api/courses/{course_id}/saved", controller.save_course, methods=["PUT"])
router.add_api_route(
    "/api/courses/{course_id}/saved",
    controller.unsave_course,
    methods=["DELETE"],
    status_code=204,
)
router.add_api_route("/api/courses/{course_id}/enrollment", controller.enroll, methods=["PUT"])
router.add_api_route(
    "/api/courses/{course_id}/chapters/{chapter}/completion",
    controller.complete,
    methods=["PUT"],
)
