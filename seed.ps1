$BaseUrl = "http://127.0.0.1:8090"
$SuperuserEmail = "admin@bamboo.ru"
$SuperuserPassword = "12345678"

$ErrorActionPreference = "Stop"

function Invoke-Pb {
    param(
        [string]$Method,
        [string]$Path,
        [hashtable]$Body = $null,
        [string]$Token = ""
    )
    $headers = @{ "Content-Type" = "application/json; charset=utf-8" }
    if ($Token -ne "") { $headers["Authorization"] = $Token }

    if ($null -ne $Body) {
        $json = $Body | ConvertTo-Json -Depth 10
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
        return Invoke-RestMethod -Uri "$BaseUrl$Path" -Method $Method -Headers $headers -Body $bytes
    } else {
        return Invoke-RestMethod -Uri "$BaseUrl$Path" -Method $Method -Headers $headers
    }
}

Write-Host "1. Авторизация суперпользователя..."
$auth = Invoke-Pb -Method "POST" -Path "/api/collections/_superusers/auth-with-password" -Body @{
    identity = $SuperuserEmail
    password = $SuperuserPassword
}
$token = $auth.token

Write-Host "2. Поиск созданных пользователей..."
$users = (Invoke-Pb -Method "GET" -Path "/api/collections/users/records" -Token $token).items
$clientUser = $users | Where-Object { $_.role -eq "client" } | Select-Object -First 1
$waiterUser = $users | Where-Object { $_.role -eq "waiter" } | Select-Object -First 1

if (-not $clientUser -or -not $waiterUser) {
    throw "Не найдены пользователи с ролями client и waiter в коллекции users!"
}

Write-Host "3. Создание регионов кухни..."
$regSichuan  = Invoke-Pb -Method "POST" -Path "/api/collections/cuisine_regions/records" -Token $token -Body @{ code = "SICHUAN";  name = "Сычуаньская кухня";  description = "Знаменита острыми блюдами, перцем хуадзяо и насыщенными соусами." }
$regCanton   = Invoke-Pb -Method "POST" -Path "/api/collections/cuisine_regions/records" -Token $token -Body @{ code = "CANTON";   name = "Кантонская кухня";   description = "Деликатная обработка продуктов, приготовление на пару, димсамы и морепродукты." }
$regBeijing  = Invoke-Pb -Method "POST" -Path "/api/collections/cuisine_regions/records" -Token $token -Body @{ code = "BEIJING";  name = "Пекинская кухня";    description = "Императорские рецепты, блюда на открытом огне, лапша и утка по-пекински." }
$regShanghai = Invoke-Pb -Method "POST" -Path "/api/collections/cuisine_regions/records" -Token $token -Body @{ code = "SHANGHAI"; name = "Шанхайская кухня";   description = "Сладковато-пряные глазури, тушение в соевом соусе и паровые булочки." }

Write-Host "4. Создание поваров..."
$chef1 = Invoke-Pb -Method "POST" -Path "/api/collections/chefs/records" -Token $token -Body @{ fullName = "Алексей Громов";   specialtyRegion = $regBeijing.id; rank = "Бренд-шеф";          experienceYears = 16; bio = "Специалист по пекинской утке и блюдам на воке." }
$chef2 = Invoke-Pb -Method "POST" -Path "/api/collections/chefs/records" -Token $token -Body @{ fullName = "Марина Соколова";  specialtyRegion = $regCanton.id;  rank = "Су-шеф димсам-цеха"; experienceYears = 9;  bio = "Мастер тонкого теста, паровых пельменей и кантонских закусок." }
$chef3 = Invoke-Pb -Method "POST" -Path "/api/collections/chefs/records" -Token $token -Body @{ fullName = "Дмитрий Ткаченко"; specialtyRegion = $regSichuan.id; rank = "Шеф горячего цеха";   experienceYears = 12; bio = "Эксперт по острым сычуаньским соусам и работе с открытым огнём." }

Write-Host "5. Создание ингредиентов..."
$ingDuck     = Invoke-Pb -Method "POST" -Path "/api/collections/ingredients/records" -Token $token -Body @{ name = "Утиная грудка";     category = "Мясо и птица";    isAllergen = $false }
$ingPepper   = Invoke-Pb -Method "POST" -Path "/api/collections/ingredients/records" -Token $token -Body @{ name = "Сычуаньский перец"; category = "Специи и соусы"; isAllergen = $false }
$ingPeanut   = Invoke-Pb -Method "POST" -Path "/api/collections/ingredients/records" -Token $token -Body @{ name = "Арахис жареный";    category = "Бакалея";         isAllergen = $true  }
$ingSesame   = Invoke-Pb -Method "POST" -Path "/api/collections/ingredients/records" -Token $token -Body @{ name = "Кунжутное масло";   category = "Специи и соусы"; isAllergen = $true  }
$ingShrimp   = Invoke-Pb -Method "POST" -Path "/api/collections/ingredients/records" -Token $token -Body @{ name = "Тигровые креветки"; category = "Морепродукты";    isAllergen = $true  }
$ingSoy      = Invoke-Pb -Method "POST" -Path "/api/collections/ingredients/records" -Token $token -Body @{ name = "Соевый соус";       category = "Специи и соусы"; isAllergen = $true  }
$ingNoodles  = Invoke-Pb -Method "POST" -Path "/api/collections/ingredients/records" -Token $token -Body @{ name = "Рисовая лапша";     category = "Бакалея";         isAllergen = $false }
$ingShiitake = Invoke-Pb -Method "POST" -Path "/api/collections/ingredients/records" -Token $token -Body @{ name = "Грибы шиитаке";     category = "Овощи и грибы";   isAllergen = $false }
$ingTofu     = Invoke-Pb -Method "POST" -Path "/api/collections/ingredients/records" -Token $token -Body @{ name = "Тофу шелковый";     category = "Бакалея";         isAllergen = $true  }
$ingGinger   = Invoke-Pb -Method "POST" -Path "/api/collections/ingredients/records" -Token $token -Body @{ name = "Имбирь свежий";     category = "Овощи и грибы";   isAllergen = $false }

Write-Host "6. Создание блюд меню..."
$dish1 = Invoke-Pb -Method "POST" -Path "/api/collections/dishes/records" -Token $token -Body @{
    articleCode = "D-101"; title = "Утка по-пекински (половина)"; region = $regBeijing.id; chef = $chef1.id
    category = "hot"; spicinessLevel = 1; price = 1890; weightGrams = 450; isVegetarian = $false
    description = "Хрустящая утка с тонкими блинчиками, свежим огурцом и соусом хойсин."
    ingredients = @($ingDuck.id, $ingSesame.id, $ingSoy.id)
}
$dish2 = Invoke-Pb -Method "POST" -Path "/api/collections/dishes/records" -Token $token -Body @{
    articleCode = "D-102"; title = "Цыплёнок Гунбао с арахисом"; region = $regSichuan.id; chef = $chef3.id
    category = "hot"; spicinessLevel = 4; price = 690; weightGrams = 320; isVegetarian = $false
    description = "Классическое сычуаньское блюдо с обжаренным арахисом и перцем чили."
    ingredients = @($ingPepper.id, $ingPeanut.id, $ingSoy.id, $ingGinger.id)
}
$dish3 = Invoke-Pb -Method "POST" -Path "/api/collections/dishes/records" -Token $token -Body @{
    articleCode = "D-103"; title = "Димсамы с тигровыми креветками"; region = $regCanton.id; chef = $chef2.id
    category = "dimsum"; spicinessLevel = 0; price = 540; weightGrams = 180; isVegetarian = $false
    description = "Прозрачные паровые пельмени из рисового теста с сочными креветками (4 шт.)."
    ingredients = @($ingShrimp.id, $ingSesame.id, $ingGinger.id)
}
$dish4 = Invoke-Pb -Method "POST" -Path "/api/collections/dishes/records" -Token $token -Body @{
    articleCode = "D-104"; title = "Острый суп Мапо Тофу"; region = $regSichuan.id; chef = $chef3.id
    category = "soups"; spicinessLevel = 5; price = 480; weightGrams = 350; isVegetarian = $true
    description = "Наваристый пряный суп с нежным тофу и грибами шиитаке."
    ingredients = @($ingPepper.id, $ingShiitake.id, $ingTofu.id, $ingSoy.id)
}
$dish5 = Invoke-Pb -Method "POST" -Path "/api/collections/dishes/records" -Token $token -Body @{
    articleCode = "D-105"; title = "Рисовая лапша с овощами и шиитаке"; region = $regShanghai.id; chef = $chef1.id
    category = "noodles"; spicinessLevel = 1; price = 450; weightGrams = 340; isVegetarian = $true
    description = "Обжаренная на воке рисовая лапша в сладковато-пряном шанхайском соусе."
    ingredients = @($ingNoodles.id, $ingShiitake.id, $ingSesame.id, $ingSoy.id)
}
$dish6 = Invoke-Pb -Method "POST" -Path "/api/collections/dishes/records" -Token $token -Body @{
    articleCode = "D-106"; title = "Битые огурцы с кешью и кунжутом"; region = $regBeijing.id; chef = $chef2.id
    category = "cold"; spicinessLevel = 2; price = 360; weightGrams = 220; isVegetarian = $true
    description = "Хрустящие огурцы в чесночно-кунжутной заправке с лёгкой остринкой."
    ingredients = @($ingSesame.id, $ingSoy.id)
}
$null = Invoke-Pb -Method "POST" -Path "/api/collections/dishes/records" -Token $token -Body @{
    articleCode = "D-999"; title = "Архивное сезонное блюдо (тест корзины)"; region = $regCanton.id; chef = $chef1.id
    category = "cold"; spicinessLevel = 0; price = 300; weightGrams = 200; isVegetarian = $true
    description = "Запись с заполненным deletedAt для проверки раздела Корзина."
    ingredients = @($ingShiitake.id)
    deletedAt = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
}

Write-Host "7. Создание клубной карты клиента (1:1)..."
$null = Invoke-Pb -Method "POST" -Path "/api/collections/club_members/records" -Token $token -Body @{
    user = $clientUser.id
    favoriteRegion = $regSichuan.id
    savedAddress = "г. Москва, Кутузовский проспект, д. 24, кв. 15"
    cardNumber = "BF-1024"
    tier = "gold"
    issuedAt = (Get-Date).AddDays(-90).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
    expiresAt = (Get-Date).AddDays(275).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
    isBlocked = $false
}

Write-Host "8. Создание столиков зала..."
$t1 = Invoke-Pb -Method "POST" -Path "/api/collections/tables/records" -Token $token -Body @{ number = 1; zone = "main_hall"; capacity = 2 }
$t2 = Invoke-Pb -Method "POST" -Path "/api/collections/tables/records" -Token $token -Body @{ number = 2; zone = "main_hall"; capacity = 4 }
$t3 = Invoke-Pb -Method "POST" -Path "/api/collections/tables/records" -Token $token -Body @{ number = 3; zone = "main_hall"; capacity = 4 }
$t4 = Invoke-Pb -Method "POST" -Path "/api/collections/tables/records" -Token $token -Body @{ number = 4; zone = "terrace";   capacity = 2 }
$t5 = Invoke-Pb -Method "POST" -Path "/api/collections/tables/records" -Token $token -Body @{ number = 5; zone = "terrace";   capacity = 6 }
$t6 = Invoke-Pb -Method "POST" -Path "/api/collections/tables/records" -Token $token -Body @{ number = 6; zone = "vip";       capacity = 8 }

Write-Host "9. Создание промокодов..."
$promo1 = Invoke-Pb -Method "POST" -Path "/api/collections/promo_codes/records" -Token $token -Body @{
    code = "BAMBOO10"; discountType = "percent"; discountValue = 10; minOrderAmount = 1000
    validUntil = (Get-Date).AddDays(60).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ"); isActive = $true
}
$promo2 = Invoke-Pb -Method "POST" -Path "/api/collections/promo_codes/records" -Token $token -Body @{
    code = "WELCOME500"; discountType = "fixed"; discountValue = 500; minOrderAmount = 2000
    validUntil = (Get-Date).AddDays(30).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ"); isActive = $true
}

Write-Host "10. Создание тестовой брони столика..."
$start = (Get-Date).Date.AddDays(1).AddHours(19).ToUniversalTime()
$end = $start.AddHours(2)
$null = Invoke-Pb -Method "POST" -Path "/api/collections/reservations/records" -Token $token -Body @{
    table = $t2.id; client = $clientUser.id; promoCode = $promo1.id
    startTime = $start.ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
    endTime = $end.ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
    guestsCount = 3; appliedDiscountPercent = 20; status = "confirmed"; comment = "Столик у окна, пожалуйста"
}

Write-Host "11. Создание тестовых заказов и позиций..."
$onlineOrder = Invoke-Pb -Method "POST" -Path "/api/collections/orders/records" -Token $token -Body @{
    orderType = "delivery"; client = $clientUser.id
    deliveryAddress = "г. Москва, Кутузовский проспект, д. 24, кв. 15"
    promoCode = $promo1.id; status = "cooking"; subtotal = 2430; discountAmount = 486; totalAmount = 1944
}
$null = Invoke-Pb -Method "POST" -Path "/api/collections/order_items/records" -Token $token -Body @{ order = $onlineOrder.id; dish = $dish1.id; quantity = 1; unitPrice = 1890; notes = "Больше соуса хойсин" }
$null = Invoke-Pb -Method "POST" -Path "/api/collections/order_items/records" -Token $token -Body @{ order = $onlineOrder.id; dish = $dish3.id; quantity = 1; unitPrice = 540;  notes = "" }

$hallOrder = Invoke-Pb -Method "POST" -Path "/api/collections/orders/records" -Token $token -Body @{
    orderType = "dine_in"; waiter = $waiterUser.id; table = $t3.id
    status = "served"; subtotal = 1050; discountAmount = 0; totalAmount = 1050
}
$null = Invoke-Pb -Method "POST" -Path "/api/collections/order_items/records" -Token $token -Body @{ order = $hallOrder.id; dish = $dish2.id; quantity = 1; unitPrice = 690; notes = "Средняя острота" }
$null = Invoke-Pb -Method "POST" -Path "/api/collections/order_items/records" -Token $token -Body @{ order = $hallOrder.id; dish = $dish6.id; quantity = 1; unitPrice = 360; notes = "" }

Write-Host "`nГотово! Все 10 коллекций наполнены данными." -ForegroundColor Green