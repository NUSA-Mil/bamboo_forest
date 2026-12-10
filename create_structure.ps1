$dirs = @(
    "lib\core",
    "lib\models",
    "lib\repositories",
    "lib\state",
    "lib\widgets",
    "lib\screens\auth",
    "lib\screens\menu",
    "lib\screens\client",
    "lib\screens\waiter",
    "lib\screens\admin"
)

foreach ($dir in $dirs) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
}

$files = @(
    "lib\main.dart",
    "lib\core\api_client.dart",
    "lib\core\api_exceptions.dart",
    "lib\core\router.dart",
    "lib\core\validators.dart",
    "lib\core\pricing_calculator.dart",
    "lib\models\app_user.dart",
    "lib\models\club_member.dart",
    "lib\models\cuisine_region.dart",
    "lib\models\chef.dart",
    "lib\models\ingredient.dart",
    "lib\models\dish.dart",
    "lib\models\restaurant_table.dart",
    "lib\models\promo_code.dart",
    "lib\models\reservation.dart",
    "lib\models\order.dart",
    "lib\repositories\pb_repository.dart",
    "lib\repositories\auth_repository.dart",
    "lib\repositories\menu_repository.dart",
    "lib\repositories\club_repository.dart",
    "lib\repositories\reservation_repository.dart",
    "lib\repositories\order_repository.dart",
    "lib\state\auth_notifier.dart",
    "lib\state\dish_list_notifier.dart",
    "lib\state\cart_notifier.dart",
    "lib\state\reservation_notifier.dart",
    "lib\state\waiter_orders_notifier.dart",
    "lib\state\admin_notifier.dart",
    "lib\widgets\app_shell.dart",
    "lib\widgets\async_state_view.dart",
    "lib\widgets\dish_card.dart",
    "lib\widgets\multi_select_chips.dart",
    "lib\widgets\pagination_bar.dart",
    "lib\screens\auth\login_screen.dart",
    "lib\screens\auth\register_screen.dart",
    "lib\screens\auth\forbidden_screen.dart",
    "lib\screens\menu\dish_list_screen.dart",
    "lib\screens\menu\dish_form_screen.dart",
    "lib\screens\client\checkout_screen.dart",
    "lib\screens\client\my_orders_screen.dart",
    "lib\screens\client\booking_screen.dart",
    "lib\screens\client\loyalty_profile_screen.dart",
    "lib\screens\waiter\waiter_terminal_screen.dart",
    "lib\screens\admin\references_screen.dart",
    "lib\screens\admin\trash_bin_screen.dart",
    "lib\screens\admin\analytics_report_screen.dart"
)

foreach ($file in $files) {
    if (-not (Test-Path $file)) {
        New-Item -ItemType File -Force -Path $file | Out-Null
    }
}

Write-Host "Structure created successfully!" -ForegroundColor Green