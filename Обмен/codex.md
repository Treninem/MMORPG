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

## Мечи и кинжалы · второй проход

Клавиши ← и → перебирают 15 вариантов, включая перестановку двух разных кинжалов. У мечей 5 профилей с одной точкой и 5 с двумя. Стенд использует статические позы, проверка измеряет совпадение маркеров и креплений.

[CC0 Game Assets, Swordtember 2022](https://opengameart.org/content/30-unique-lowpoly-swords-cc0-swordtember2022). Из архива взяты отдельные модели, Draco распакован в Blender 5.2. [daniloMattos, Simple 3d Dagger](https://opengameart.org/content/simple-3d-dagger) переведён в GLB с текстурами 512 px.

| Модель | Прямой архив | Лицензия | Путь от Обмен |
|---|---|---|---|
| 18-Geometric | [ZIP](https://opengameart.org/sites/default/files/swordtember2022_glb_0.zip) | CC0 | Стенд хвата/assets/18-Geometric.glb |
| 19-Heirloom | [ZIP](https://opengameart.org/sites/default/files/swordtember2022_glb_0.zip) | CC0 | Стенд хвата/assets/19-Heirloom.glb |
| 27-Pattern | [ZIP](https://opengameart.org/sites/default/files/swordtember2022_glb_0.zip) | CC0 | Стенд хвата/assets/27-Pattern.glb |
| 9-Floral | [ZIP](https://opengameart.org/sites/default/files/swordtember2022_glb_0.zip) | CC0 | Стенд хвата/assets/9-Floral.glb |
| 20-Leaf | [ZIP](https://opengameart.org/sites/default/files/swordtember2022_glb_0.zip) | CC0 | Стенд хвата/assets/20-Leaf.glb |
| 22-Antler | [ZIP](https://opengameart.org/sites/default/files/swordtember2022_glb_0.zip) | CC0 | Стенд хвата/assets/22-Antler.glb |
| 24-Coral | [ZIP](https://opengameart.org/sites/default/files/swordtember2022_glb_0.zip) | CC0 | Стенд хвата/assets/24-Coral.glb |
| 26-Wooden | [ZIP](https://opengameart.org/sites/default/files/swordtember2022_glb_0.zip) | CC0 | Стенд хвата/assets/26-Wooden.glb |
| Dagger002 | [ZIP](https://opengameart.org/sites/default/files/dagger002.zip) | CC0 | Стенд хвата/assets/dagger002.glb |

Godot 4.7.1, графический --self-test --shots, 90/90, FAIL=0, максимальная ошибка маркера 0,00036 мм. Изменены GripLab.gd, этот журнал и девять GLB из таблицы. Броня проверяется отдельно.

## Броня · третий проход

Предыдущий этап [4ead971](https://github.com/Treninem/MMORPG/commit/4ead97127d1cff1213fe465d09c2a15381677ee4). Заняты только GripLab.gd, .gitignore мини-проекта, 11 GLB внутри assets/armor и Обмен/codex.md. Клавиша A снимает и возвращает комплект. Для смены экипировки используйте ← и →, Tab меняет скелет, пробел меняет позу.

| Модель | Прямой файл | Лицензия | Путь от Обмен |
|---|---|---|---|
| Шлем, корпус, пояс, поножи, сапоги | [DefecateRainbows](https://opengameart.org/sites/default/files/knightStanding.blend) | [CC0](https://opengameart.org/content/low-poly-knight) | Стенд хвата/assets/armor/{helm,chest,belt,thigh_l,thigh_r,shin_l,shin_r,boot_l,boot_r}.glb |
| Парные латные перчатки | [Stuffin3D](https://stuffin3d.com/assets/512/knight-gauntlets.glb) | [CC0](https://stuffin3d.com/en/model/knight-gauntlets) | Стенд хвата/assets/armor/{glove_l,glove_r}.glb |

В Blender 5.2 разделены готовые детали, перенесены исходные цвета материалов рыцаря. Низ комплекта составлен из пояса и защитных секций ног. Тканевых штанов в исходнике нет. Для показа под бронёй уменьшены радиусы вспомогательных цилиндров корпуса и ног и сферы головы. Длины костей сохранены. Извлечённые движком копии текстур исключены из Git.

Запуск из корня по командам выше. Godot 4.7.1, графический и headless прогоны дали 90/90, FAIL=0, по 11 частей на вариант. Проверяются наличие деталей, привязка, расстояние до сустава и совпадение маркеров. Кадры в .godot/armor{0,1}_{0,1,2}.png. На стенде нет базовой одежды и анатомической модели кистей. Полное отсутствие пересечений в анимации не подтверждено. Основной проект не изменялся.

## Базовая одежда

[MakeHuman system assets, CC0](https://static.makehumancommunity.org/assets/assetpacks.html), [прямой ZIP](https://files2.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip), clothes/male_casualsuit01. В Стенд хвата/assets/cloth находятся исходный OBJ и diffuse PNG. Это общий меш рубашки и тканевых штанов. В Cloth.gd он подгоняется по пропорциям скелета и получает веса, под бронёй скрываются закрытые участки. GripLab.gd включает одежду по C и броню по A. Изменены только эти файлы и журнал.

Godot 4.7.1, --self-test --shots и --self-test --shots --cloth. По 90/90 проверок статических поз с бронёй и без неё. Проверяются меш и количество привязок скелета, геометрические пересечения требуют визуальной проверки.

## Анимации

Одежда синхронизирована в [cc35465](https://github.com/Treninem/MMORPG/commit/cc35465125b977fbe4f4b26d0fa19431028d4c7a). На этом этапе изменены GripLab.gd, fixtures/UAL.json и журнал. [Quaternius Universal Animation Library Standard, CC0](https://quaternius.com/packs/universalanimationlibrary.html), [GLB](https://github.com/WaviestSun/atelier-packs/releases/download/characters-1/UAL1_Standard.glb), SHA256 69591853d817488edaa8fd9bf8fc1d821eaeaf789f8627b3cd23b41c4ed67997. Извлечены ключи вращений и движения таза Sword_Idle, Walk_Loop и Sword_Attack. Повороты перенесены относительно исходной позы. Двуручный вариант дополнен коррекцией обеих рук. Поддерживаются те же три клипа для всех предметов.

Пробел меняет клип, P ставит на паузу, Tab меняет фигуру, A переключает броню, C переключает одежду, стрелки влево и вправо перебирают предметы.

~~~powershell
godot --headless --path "Обмен/Стенд хвата" --editor --import
godot --path "Обмен/Стенд хвата" --rendering-method gl_compatibility -- --self-test --shots
godot --path "Обмен/Стенд хвата" --rendering-method gl_compatibility -- --self-test --shots --cloth
~~~

Godot 4.7.1, оба запуска 90/90, FAIL=0, по 1170 замеров (13 моментов × 15 вариантов × 3 клипа × 2 скелета). Максимальное расхождение маркеров менее 0,001 мм. Снимки в .godot/animated* и .godot/base*. Тест проверяет движение, крепления, расстояние до суставов и наличие слоёв. Не проверяет треугольники на пересечения. В некоторых ракурсах видны зазоры у рукавов, открытые края ткани и складки у локтей. У манекенов без брони кисти показаны маркерами, нет мешей стоп и пальцев. В основной проект ничего не переносилось.

## Рукава

GripLab.gd и Cloth.gd. Перенесены центры сечений рукавов и нижний край перчаток, добавлены три вспомогательные кости на сгиб. Два запуска --self-test --shots с бронёй и с --cloth прошли по 90/90, 1170 замеров каждый. Это проверка привязок. Отдельно проверяются поверхности и просветы.

## Проверка поверхностей после [7339dc2](https://github.com/Treninem/MMORPG/commit/7339dc28bdedcb580d0c5668c5ffff7e0f791474)

GripLab.gd и Cloth.gd меняют направление локтя, положение кистей при двухточечной привязке, границу рукава, воротник и подгонку ткани под бронёй. SurfaceAudit.gd выгружает данные мешей и трансформации костей после применения клипа. surface_check.py использует Blender 5.2 BVHTree для поиска пересечений треугольников ткани и каждой детали. Запуск после импорта из корня:

~~~powershell
godot --headless --path "Обмен/Стенд хвата" -s res://SurfaceAudit.gd
blender -b -t 2 -Y --python-exit-code 1 --python "Обмен/Стенд хвата/surface_check.py"
~~~

В .godot/body0.csv и body1.csv записаны числа пар треугольников, копии в fixtures/contacts0.csv (Male) и contacts1.csv (Female). pose соответствует порядку REPORT_POSES, mode порядку FILES, время равно frame / 12 от длины клипа. По 585 строк на фигуру, по 228 различных наборов трансформаций. Одинаковые позы при смене предмета повторяются. Графический тест с бронёй и без неё по 90/90, 1170 замеров на прогон.

На обеих фигурах у пояса и стоп 0 пересечений с тканью. У шлема 0 и 15 из 585 соответственно, у второй фигуры в Sword_Attack при frame=2. Нагрудник, обе перчатки и секции ног пересекают ткань в каждом замере. Пиковое число пар нагрудника до и после коррекции 1401 → 538 и 1511 → 561. Контакт в местах нахлёста учитывается. Тест не измеряет глубину, видимость, самопересечения или зазор между поверхностями. Визуальная проверка отдельных кадров не гарантирует идеальную посадку во всех фазах.

## Подгонка ткани по форме брони

Изменены GripLab.gd, LayerFit.gd, SurfaceAudit.gd, surface_check.py и две таблицы fixtures/contacts*.csv. При надетой броне LayerFit.gd вычисляет положение ткани по весам двух костей и обрезает её по 26 опорным плоскостям каждой детали с запасом 0,6 мм. На границах интерполируются UV и нормали. Секции поножей укорочены у колена. Кэш хранит до 144 положений. На первом показе двух проверенных поз расчёт занимал около 72–80 мс, для основной игры нужна оптимизация.

Команды проверки поверхностей те же, что выше. Экспортируется фактическая сетка после подгонки в каждой позе. Blender проверяет её по треугольникам исходных 11 деталей. Пустая ткань, неполное число строк или пересечение вызывают ошибку. По 585 строк на фигуру, 228 уникальных сочетаний геометрии на фигуру, ноль пар пересекающихся треугольников. Проверка дискретная. Она не доказывает отсутствие зазоров в углублениях вогнутых деталей, самопересечений или контакта между отсчётами. Тестовые снимки ходьбы и атаки проверены локально. Без брони используется исходная привязка одежды.

## Стенд — ускорение ткани
Заняты LayerFit.gd, Bake.gd, fixtures/cloth.bin и FrameBench.gd. Из папки стенда пересборка через godot --headless -s res://Bake.gd, проверка через godot --resolution 960x640 --rendering-method gl_compatibility -s res://FrameBench.gd.
1668 записей с выборочным чтением. При новой геометрии или позе остаётся расчёт на месте. UHD 610, режим 10, атака 46 кадров с ожиданием кадра движка на каждом шаге. Первый проход 13,4/13,5 → 57,6/57,4 FPS, повтор 58,7/60,1. Максимум первого прохода 42,45/31,59 мс. Это замер проигрывания после загрузки, редкие задержки остаются. Дальше проверка промежуточных поз.

## Стенд — промежуточные позы
Изменены SurfaceAudit.gd, surface_check.py и fixtures/contacts0.csv, fixtures/contacts1.csv. Из каталога стенда запустить godot --headless -s res://SurfaceAudit.gd и blender -b -t 2 -Y --python-exit-code 1 --python surface_check.py. Результаты .godot/body0.csv и body1.csv сохранены в fixtures.
На каждой фигуре 4125 проверок (1650 различных состояний), включая 2040 середин интервалов между кадрами 30 Гц. Все 15 режимов, стойка, шаг и атака. Blender BVH не обнаружил пересечений ткани с 11 частями брони на сетке 60 Гц. Между отсчётами гарантии нет. godot -- --self-test и godot -- --self-test --cloth прошли по 90 сценариев и 1170 кадров без ошибок. Остаются редкие длинные кадры, новые позы вне пакета требуют живой подрезки. Основную игру не менял.

## Стенд — новые позы в движении
GripLab.gd, LayerFit.gd и FabricClip.gdshader используют скиннинг Godot и отсечение фрагментов по 26 плоскостям каждой детали. Сетка при показе остаётся целой. Для экспорта и проверки геометрии сохранена подрезка CPU в SurfaceAudit.gd и Bake.gd, вручную через -- --cpu-cut. Её стоимость на новых позах не изменилась.
В каталоге стенда выполнить godot --resolution 960x640 --rendering-method gl_compatibility -s res://FrameBench.gd и аналогично -s res://DisplayCheck.gd. UHD 610, режим 10. Ходьба и атака, по три прохода на фигуру (первый, повтор, промежуточные позы), после прогрева 516 кадров, 59,9–60 FPS, максимум 17,81 мс. Промежуточные кадры атаки до изменения 11,6/13,1 FPS, после 60/60. Загрузка и переключение моделей вне замера.
30 сравнений кадров стойки, шага и атаки с CPU, максимум 4 пикселя с разницей канала выше 32 из 255 при лимите 10. Это визуальная проверка, не проверка скрытых треугольников. godot -- --self-test --shots прошёл 90 сценариев, 1170 кадров. Остальные разрешения и видеокарты не измерялись.

## Переключения — фигуры и броня
GripLab.gd, Cloth.gd, LayerFit.gd, PrepareDisplay.gd, fixtures/display.bin, SwitchBench.gd. После изменения пропорций, ткани или геометрии брони повторить godot --headless -s res://PrepareDisplay.gd. Без файла включается живой расчёт. Тест godot --resolution 960x640 --rendering-method gl_compatibility -s res://SwitchBench.gd. Первый кадр от начала работы движка 4156 → 1083 мс (кэш ОС не очищался), максимальный кадр при Tab 215 → 17,25 мс, при серии A/Tab 101 → 17,65 мс. DisplayCheck.gd прошёл, худшее расхождение 4 пикселя. Осталась первая загрузка оружия, до 440 мс.

## Переключения — оружие и движение
GripLab.gd запрашивает остальные сцены оружия в фоне, SwitchBench.gd регистрирует длинные кадры. Godot 4.7.1, UHD 610. Команда godot --resolution 960x640 --rendering-method gl_compatibility -s res://SwitchBench.gd и вариант с -- --immediate. Новый процесс, кэш ОС и драйвера не очищался. Обычный прогон после изменений: первый кадр 1129 мс, первые 45 кадров 59,3 FPS. Tab 60,2, броня 60,1, 15 режимов оружия 60,0, повтор 60,0, ходьба и атака обеих фигур 60,0 FPS. При смене оружия сразу после первого кадра 59,6 FPS, максимум 28,94 мс. В первом пробном прогоне фоновой загрузки был выброс 814,57 мс, обработчик смены до 5,53 мс. Причина вне замера обработчика не установлена, в трёх новых запусках не повторился. При раннем выборе ещё загружаемой модели возможно ожидание. godot -- --self-test --shots прошёл 90/90, 1170 кадров.

## Диагностика первого показа
SwitchBench.gd, ColdBench.ps1. Из стенда ./ColdBench.ps1 -Godot <путь к console.exe> -Runs 1. Копия в .godot/cold-* с импортированными ресурсами и уникальным именем для чистого пользовательского кэша Godot. Кэш ОС и драйвера сохраняется. 91 команда подряд и 80 кадров в движении. При первом появлении dagger, 18-Geometric и 19-Heirloom измерены 1498, 1224 и 1218 мс между frame_pre_draw и frame_post_draw, ввод 3–6 мс. По времени соответствуют трём новым SceneShaderGLES3. Повторный запуск той же копии без очистки не показал таких пауз. Старый кадр 815 мс без фазовой трассы, точная ретроспективная привязка невозможна. Отдельно проверяем ожидание загрузки в mount.

## Холодные запуски после исправления
GripLab.gd и WeaponFinish.gdshader. Загружаем 15 сцен до ввода, единый шейдер использует исходные цвета, текстуры, карты нормалей, эмиссию и каналы B/G металлической поверхности и шероховатости. Для сравнения предусмотрен -- --original-materials. При сравнении 15 режимов в одной позе до 16 пикселей с разницей более 16/255 на канал.
./ColdBench.ps1 -Godot <путь к console.exe> -Runs 3. Godot 4.7.1, UHD 610, 960×640, три новых пользовательских кэша Godot, сохранены импорт, кэш ОС и драйвера. Первый кадр 9375/9546/9632 мс. По 91 команде с первого кадра (два круга оружия, 30 смен брони, 31 смена фигуры), 58,9/59,0/58,9 FPS, p95 17,33/17,40/17,38 мс, максимумы 36,27/37,03/38,39 мс. Ходьба и атака обеих фигур 60 FPS, максимум 17,46 мс. godot -- --self-test --shots 90/90, 1170 кадров. Осталась стоимость начальной компиляции и небольшой всплеск на первой команде. Длительных пауз при появлении материалов больше не наблюдалось.

## Дальний бой — арбалет
Стенд хвата/GripLab.gd, Crossbow.gd, RangedCheck.gd. B включает и выключает цикл 2,9 с, Space повторяет, Tab меняет фигуру, P пауза. Прицеливание, полёт болта, подача левой рукой, возврат. Без расчёта попаданий и урона.
- [KayKit Adventurers 1.0, CC0](https://codeload.github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/zip/refs/heads/main) — Стенд хвата/assets/crossbow_1handed.gltf, arrow.gltf, одноимённые bin и существующая rogue_texture.png. Лицензия в LICENSE.txt архива.
- [Quaternius UAL Standard, CC0](https://github.com/WaviestSun/atelier-packs/releases/download/characters-1/UAL1_Standard.glb) — Стенд хвата/fixtures/Ranged.json, адаптация Pistol_Aim_Neutral, Pistol_Shoot, Pistol_Reload с коррекцией обеих рук.
godot --resolution 960x640 --rendering-method gl_compatibility -s res://RangedCheck.gd, для снимков добавить -- --shots. По 175 кадров с шагом 1/60 с, RANGED_OK, 58,49 и 60,24 FPS без снимков, ошибка привязки и передачи меньше 1 мм. godot -- --self-test прошёл 90/90, 1170 кадров. Пересечения всех треугольников в новом клипе не проверялись.

## Арбалет — проверка ткани
SurfaceAudit.gd и surface_check.py. Из папки стенда godot --headless -s res://SurfaceAudit.gd -- --ranged, затем blender -b -t 2 -Y --python-exit-code 1 --python surface_check.py -- --ranged. Отдельные отчёты .godot/shot0.csv и shot1.csv. В стойке по 175 кадров с шагом 1/60 секунды на каждую фигуру. Пересечений подрезанной сетки ткани с 11 частями брони нет. Геометрия оружия в этот тест не входит.

## Стрельба на шаге
GripLab.gd, Crossbow.gd, RangedCheck.gd, SurfaceAudit.gd, surface_check.py. B — арбалет, W — ходьба на месте или стойка. За один выстрел проходят два цикла Walk_Loop. Поворот таза компенсируется в позвоночнике. W сохраняет фазу и траекторию уже выпущенного болта, без плавного перехода ног.
Godot --resolution 960x640 --rendering-method gl_compatibility -s res://RangedCheck.gd -- --walk. Проверены обе фигуры, по 175 кадров с шагом 1/60 с. 58,26 и 60,37 FPS, расхождение хвата и передачи менее 1 мм, смена режима в полёте прошла. Для снимков добавить --shots. Тест стоя и self-test 90/90 прошли. SurfaceAudit.gd и surface_check.py с -- --ranged --walk дали 0 пересечений ткани с 11 частями брони, отчёты .godot/walkshot0.csv и walkshot1.csv. Без проверки столкновений болта и оружия.

## Плавная смена стойки арбалета
GripLab.gd и RangedCheck.gd. W плавно смешивает таз и ноги за 0,32 с без пересборки скелета. В полёте сохраняется точка выпуска. Движение на месте, без фиксации стоп на поверхности.
godot --resolution 960x640 --rendering-method gl_compatibility -s res://RangedCheck.gd -- --walk. RANGED_OK. На двух фигурах 24 переключения за 696 кадров переходных сценариев с шагом 1/60 с, включая реверс, выстрел и передачу болта. Максимальное смещение стопы за шаг 5,12 см или меньше. godot -- --self-test прошёл 90/90, 1170 кадров.

## Опора при стрельбе из арбалета
GripLab.gd и FootCheck.gd. Двухзвенная обратная кинематика ног, коррекция таза, фиксация подошвы на плоском полу стенда при шаге на месте. Только режим B.
godot --resolution 960x640 --rendering-method gl_compatibility -s res://FootCheck.gd. У обеих фигур проверены все вершины сапог в 2094 позах (120 Гц, стойка, шаг, переключения). Максимум смещения при опоре 0,000745 мм, отклонение от пола до 0,00568 мм. Подъём 14,5 см. RangedCheck.gd -- --walk прошёл, self-test 90/90, 1170 кадров. Склоны и перемещение по карте не проверялись.

## Арбалет — уклон и ступени
GripLab.gd, FootCheck.gd, TerrainCheck.gd. В режиме B клавиша G переключает пол, ±15° и ступени вверх/вниз 14×40 см. W включает шаг на месте. Стопы ориентированы по плоскости или закреплены по центрам двух соседних ступеней. Проход по всей лестнице и произвольный рельеф не реализованы.
godot --resolution 960x640 --rendering-method gl_compatibility -s res://FootCheck.gd -- 1 (повторить для 0–4). FOOT_OK на всех пяти поверхностях, 10470 отсчётов при 120 Гц на двух фигурах. При непрерывном шаге смещение опорного сапога менее 0,001 мм. Стойка и смены режима прошли с допуском 1 мм. godot --resolution 960x640 -s res://TerrainCheck.gd проверил хват и передачу болта, TERRAIN_OK. Кадры в .godot/terrain*.png.
