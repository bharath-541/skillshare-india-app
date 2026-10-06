from fastapi import APIRouter, Depends

from ..controllers import payment_controller as controller
from ..middlewares.auth import auth_limit

router = APIRouter(tags=["Payments"])
router.add_api_route(
    "/api/payments/orders",
    controller.create_order,
    methods=["POST"],
    status_code=201,
    dependencies=[Depends(auth_limit)],
)
router.add_api_route("/api/payments/verify", controller.verify, methods=["POST"])
router.add_api_route("/api/payments/history", controller.history, methods=["GET"])
router.add_api_route(
    "/api/payments/orders/{order_id}/reconcile",
    controller.reconcile,
    methods=["POST"],
    dependencies=[Depends(auth_limit)],
)
router.add_api_route("/api/payments/webhook", controller.webhook, methods=["POST"])
