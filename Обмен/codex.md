# Codex · первый проход

[Код 52f1838](https://github.com/Treninem/MMORPG/commit/52f1838145042ef7654abdae5f26054e4bbc3711) в codex/weapon-grips. Изменены только Стенд хвата/GripLab.gd, локальные правила игнорирования импорта стенда и этот журнал. Интеграции в игру нет.

В мини-проекте клавиши 1–3 выбирают одиночный меч, двуручную модель или пару экземпляров кинжала. Клавиши 4–6 включают три щита вместе с мечом. Tab меняет фигуру, пробел меняет тестовую позу. Общий mount использует профили размера, поворота и контакта. Обе руки позиционируются с сохранением длин сегментов.

## Проверка из корня

~~~powershell
godot --headless --path "Обмен/Стенд хвата" --editor --import
godot --headless --path "Обмен/Стенд хвата" -- --self-test
godot --path "Обмен/Стенд хвата" --rendering-method gl_compatibility -- --self-test --shots
~~~

Godot 4.7.1. Исходный тест 18/18. После доработки оба прогона 36/36, FAIL=0, максимальная ошибка маркеров меньше 0,001 мм при допуске 2 мм. Снимки теста остаются локально в .godot. Это три статические позы на двух скелетах. Сплошной поверхности ладоней и базовой одежды в стенде нет. Пересечения пальцев и непрерывные анимации не проверены.

## Реестр

Все шесть моделей уже были в ветке после синхронизации. Kay Lousberg, KayKit Adventurers Standard. [Лицензия](Стенд%20хвата/assets/LICENSE-KayKit.txt). Путь внутри [официального ZIP](https://codeload.github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/zip/refs/heads/main) — Assets/gltf. У щитов в репозитории данные встроены.

| Модель | Прямой архив | Лицензия | Путь от Обмен |
|---|---|---|---|
| sword_1handed | [ZIP](https://codeload.github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/zip/refs/heads/main) | CC0 | Стенд хвата/assets/sword_1handed.gltf |
| sword_2handed | [ZIP](https://codeload.github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/zip/refs/heads/main) | CC0 | Стенд хвата/assets/sword_2handed.gltf |
| dagger | [ZIP](https://codeload.github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/zip/refs/heads/main) | CC0 | Стенд хвата/assets/dagger.gltf |
| shield_round | [ZIP](https://codeload.github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/zip/refs/heads/main) | CC0 | Стенд хвата/assets/shield_round.gltf |
| shield_square | [ZIP](https://codeload.github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/zip/refs/heads/main) | CC0 | Стенд хвата/assets/shield_square.gltf |
| shield_spikes | [ZIP](https://codeload.github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/zip/refs/heads/main) | CC0 | Стенд хвата/assets/shield_spikes.gltf |

## Осталось

До требуемого набора недостаёт двух разных одноручных и двух двуручных моделей, второго уникального кинжала и раздельных шлема, нагрудника, перчаток, штанов и сапог. В проверенной папке официального архива их нет. Цветовой вариант не учитывался. Остановлено после первого рабочего прохода.
