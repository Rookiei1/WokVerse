#!/usr/bin/env python3
"""Generate complete 9-language InfoPlist.xcstrings and Localizable.xcstrings for WokVerse."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LOCALES = ["en", "zh-Hans", "zh-Hant", "ja", "ko", "ar", "es", "fr", "de"]

INFO_PLIST_STRINGS = {
    "CFBundleDisplayName": {
        "en": "WokVerse",
        "zh-Hans": "Wok宇宙",
        "zh-Hant": "Wok宇宙",
        "ja": "Wokユニバース",
        "ko": "Wok유니버스",
        "ar": "عالم Wok",
        "es": "WokVerse",
        "fr": "WokVerse",
        "de": "WokVerse",
    },
    "CFBundleName": {
        "en": "WokVerse",
        "zh-Hans": "Wok宇宙",
        "zh-Hant": "Wok宇宙",
        "ja": "Wokユニバース",
        "ko": "Wok유니버스",
        "ar": "عالم Wok",
        "es": "WokVerse",
        "fr": "WokVerse",
        "de": "WokVerse",
    },
}

# key -> [en, zh-Hans, zh-Hant, ja, ko, ar, es, fr, de]
TRANSLATIONS = {
    # Common
    "common.done": ["Done", "完成", "完成", "完了", "완료", "تم", "Listo", "Terminé", "Fertig"],
    "common.cancel": ["Cancel", "取消", "取消", "キャンセル", "취소", "إلغاء", "Cancelar", "Annuler", "Abbrechen"],
    "common.skip": ["Finish", "结束", "結束", "終了", "종료", "إنهاء", "Terminar", "Terminer", "Beenden"],
    "common.owned": ["Owned", "已拥有", "已擁有", "所持済", "보유중", "مملوك", "Adquirido", "Acquis", "Im Besitz"],
    "common.equipped": ["Equipped", "穿戴中", "穿戴中", "装備中", "착용중", "مجهّز", "Equipado", "Équipé", "Ausgerüstet"],
    "common.equip": ["Wear", "换上", "換上", "着る", "입기", "ارتداء", "Usar", "Porter", "Anziehen"],
    "common.use": ["Use", "使用", "使用", "使う", "사용", "استخدام", "Usar", "Utiliser", "Benutzen"],
    "common.visit": ["Go", "前往", "前往", "行く", "이동", "زيارة", "Ir", "Aller", "Hin"],

    # HUD & Tabs
    "hud.dayClock": ["Day %d · %@", "第 %d 天 · %@", "第 %d 天 · %@", "%d日目 · %@", "%d일차 · %@", "اليوم %d · %@", "Día %d · %@", "Jour %d · %@", "Tag %d · %@"],
    "hud.rentCountdown": ["Rent in %dd ($%d)", "%d天后交租 ($%d)", "%d天後交租 ($%d)", "家賃あと%d日 ($%d)", "월세 D-%d ($%d)", "الإيجار بعد %d يوم ($%d)", "Alquiler en %dd ($%d)", "Loyer dans %dj ($%d)", "Miete in %dT ($%d)"],
    "hud.tapWalkHint": ["Tap ground to walk · Drag to pan", "点地面走动 · 拖动看全景", "點地面走動 · 拖動看全景", "タップで移動・ドラッグで視点", "바닥 탭 이동 · 드래그 시점", "انقر للمشي · اسحب للاستعراض", "Toca para caminar · Arrastra", "Touchez pour marcher · Glissez", "Tippen zum Gehen · Ziehen"],
    "stat.energy": ["Energy", "精力", "精力", "元気", "체력", "الطاقة", "Energía", "Énergie", "Energie"],
    "stat.hunger": ["Food", "饱腹", "飽腹", "満腹", "포만", "الشبع", "Comida", "Faim", "Hunger"],
    "stat.mood": ["Mood", "心态", "心態", "気分", "기분", "المزاج", "Ánimo", "Humeur", "Laune"],
    "tab.shop": ["Shop", "商店升级", "商店升級", "ショップ", "상점", "المتجر", "Tienda", "Boutique", "Shop"],
    "tab.town": ["Town", "人脉技能", "人脈技能", "街・スキル", "이웃·스킬", "الحي", "Pueblo", "Ville", "Stadt"],
    "tab.bag": ["Bag", "背包", "背包", "バッグ", "가방", "الحقيبة", "Bolsa", "Sac", "Tasche"],
    "tab.journal": ["Life", "日记设置", "日記設定", "日記・設定", "일기·설정", "اليوميات", "Diario", "Journal", "Tagebuch"],

    # Time slots
    "time.morning": ["Morning", "清晨", "清晨", "朝", "아침", "صباحاً", "Mañana", "Matin", "Morgen"],
    "time.noon": ["Noon", "正午", "正午", "昼", "점심", "ظهراً", "Mediodía", "Midi", "Mittag"],
    "time.evening": ["Evening", "傍晚", "傍晚", "夕方", "저녁", "مساءً", "Tarde", "Soir", "Abend"],
    "time.night": ["Night", "夜晚", "夜晚", "夜", "밤", "ليلاً", "Noche", "Nuit", "Nacht"],
    "time.lateNight": ["Late Night", "深夜", "深夜", "深夜", "심야", "آخر الليل", "Madrugada", "Tard", "Spätnacht"],

    # Locations
    "loc.apartment.title": ["Studio", "出租屋", "出租屋", "ワンルーム", "원룸", "الشقة", "Estudio", "Studio", "Apartment"],
    "loc.apartment.subtitle": ["Your cozy base", "温馨小窝", "溫馨小窩", "小さな拠点", "나만의 아지트", "قاعدتك الدافئة", "Tu base", "Votre refuge", "Dein Zuhause"],
    "loc.street.title": ["Wok Street", "沃克老街", "沃克老街", "ウォック通り", "워크 거리", "شارع Wok", "Calle Wok", "Rue Wok", "Wok-Straße"],
    "loc.street.subtitle": ["Mart, Café & Gym", "便利店、咖啡馆与铁馆", "便利店、咖啡館與鐵館", "店・カフェ・ジム", "마트·카페·헬스장", "متجر ومقهى ونادٍ", "Tienda, café y gym", "Épicerie, café et gym", "Markt, Café & Gym"],
    "loc.office.title": ["Office", "写字楼", "寫字樓", "オフィス", "오피스", "المكتب", "Oficina", "Bureau", "Büro"],
    "loc.office.subtitle": ["9-to-5 grind", "搬砖工位", "搬磚工位", "デスクワーク", "직장 출근", "عمل مكتبي", "Trabajo de oficina", "Travail de bureau", "Bürojob"],
    "loc.nightMarket.title": ["Night Market", "霓虹夜市", "霓虹夜市", "ナイト市場", "야시장", "السوق الليلي", "Mercado", "Marché", "Nachtmarkt"],
    "loc.nightMarket.subtitle": ["Sizzling Wok Stall", "爆炒烟火摊", "爆炒煙火攤", "熱々屋台", "불맛 포장마차", "كشك القلي الساخن", "Puesto de wok", "Stand de wok", "Wok-Stand"],
    "loc.rooftop.title": ["Rooftop", "天台夜色", "天台夜色", "屋上", "옥상", "السطح", "Azotea", "Toit", "Dach"],
    "loc.rooftop.subtitle": ["City breeze & cat", "吹风撸猫想人生", "吹風撸貓想人生", "夜景と看板猫", "야경과 길고양이", "نسيم المدينة والقطة", "Brisa y gato", "Brise et chat", "Stadtblick & Katze"],

    # Stages
    "stage.basement": ["Basement Wok", "出租屋打工人", "出租屋打工人", "駆け出しウォック", "자취 입문자", "بداية متواضعة", "Principiante", "Débutant", "Anfänger"],
    "stage.street": ["Street Regular", "老街熟面孔", "老街熟面孔", "通りの常連", "동네 단골", "وجه مألوف", "Habitual", "Habitué", "Stammgast"],
    "stage.hustle": ["Side-Hustle Pro", "副业起飞", "副業起飛", "副業エース", "부업 마스터", "نجم الأعمال الجانبية", "Emprendedor", "Pro indépendant", "Nebenjob-Profi"],
    "stage.boss": ["Wok Boss", "沃克大老板", "沃克大老闆", "ウォック社長", "워크 사장님", "زعيم Wok", "Jefe Wok", "Patron Wok", "Wok-Chef"],
    "stage.legend": ["WokVerse Legend", "Wok宇宙传奇", "Wok宇宙傳奇", "伝説のウォック", "워크버스의 전설", "أسطورة عالم Wok", "Leyenda WokVerse", "Légende WokVerse", "WokVerse-Legende"],

    # Skills
    "skill.cooking": ["Cooking", "厨艺", "廚藝", "料理", "요리", "الطبخ", "Cocina", "Cuisine", "Kochen"],
    "skill.tech": ["Tech & Craft", "编程创作", "程式創作", "開発・制作", "개발·창작", "التقنية", "Tecnología", "Tech & Création", "Tech & Kreativ"],
    "skill.fitness": ["Fitness", "体能", "體能", "体力", "체력 단련", "اللياقة", "Fitness", "Forme", "Fitness"],
    "skill.charisma": ["Charisma", "社交魅力", "社交魅力", "社交力", "사교성", "الكاريزما", "Carisma", "Charisme", "Charisma"],

    # Outfits
    "outfit.classicHoodie.name": ["Classic Hoodie", "经典连帽卫衣", "經典連帽衛衣", "定番パーカー", "클래식 후드", "هودي كلاسيكي", "Sudadera clásica", "Sweat classique", "Klassischer Hoodie"],
    "outfit.classicHoodie.desc": ["Comfy everyday starter wear", "百搭日常起步穿搭", "百搭日常起步穿搭", "毎日着られる基本服", "편안한 기본 후드티", "ملابس يومية مريحة", "Ropa cómoda diaria", "Tenue confortable", "Bequeme Alltagskleidung"],
    "outfit.doomerBeanie.name": ["Midnight Beanie", "深夜黑针织帽", "深夜黑針織帽", "深夜ニット帽", "심야 비니 세트", "قبعة منتصف الليل", "Gorro nocturno", "Bonnet de nuit", "Mitternachts-Beanie"],
    "outfit.doomerBeanie.desc": ["+2 Mood per action, lo-fi aura", "每次行动心态+2，深夜氛围拉满", "每次行動心態+2，深夜氛圍拉滿", "行動ごとに気分+2", "행동당 기분 +2, 감성 보너스", "+2 مزاج لكل نشاط", "+2 Ánimo por acción", "+2 Humeur par action", "+2 Laune pro Aktion"],
    "outfit.cafeApron.name": ["Barista Apron", "咖啡师围裙套装", "咖啡師圍裙套裝", "バリスタエプロン", "바리스타 앞치마", "مريول باريستا", "Delantal barista", "Tablier barista", "Barista-Schürze"],
    "outfit.cafeApron.desc": ["+8% cash pay & +2 Mood", "收入+8%，行动心态+2", "收入+8%，行動心態+2", "収入+8%、気分+2", "수입 +8%, 기분 +2", "+8% دخل و+2 مزاج", "+8% ingresos y +2 Ánimo", "+8% gains et +2 Humeur", "+8% Einkommen & +2 Laune"],
    "outfit.gymTank.name": ["Iron Gym Tank", "街头铁馆背心", "街頭鐵館背心", "ジムタンクトップ", "헬스 나시 세트", "قميص النادي", "Camiseta gym", "Débardeur sport", "Gym-Tanktop"],
    "outfit.gymTank.desc": ["Headband + sporty look", "红发带+健身背心，精气神十足", "紅髮帶+健身背心，精氣神十足", "ヘアバンド付きスポーツ服", "헤어밴드와 운동복 스타일", "إطلالة رياضية نشطة", "Estilo deportivo", "Look sportif", "Sportlicher Look"],
    "outfit.officeSuit.name": ["Sharp Suit", "精英西装", "精英西裝", "勝負スーツ", "정장 수트", "بدلة رسمية", "Traje elegante", "Costume chic", "Business-Anzug"],
    "outfit.officeSuit.desc": ["+12% work & gig payout", "打工与副业收入提升12%", "打工與副業收入提升12%", "仕事収入+12%", "업무 수입 +12%", "+12% أرباح العمل", "+12% ganancias laborales", "+12% revenus de travail", "+12% Job-Einkommen"],
    "outfit.chefMaster.name": ["Master Wok Chef", "中华小当家厨师服", "中華小當家廚師服", "炎の料理人セット", "마스터 셰프복", "زي شيف Wok", "Chef maestro", "Chef maître", "Meisterkoch-Set"],
    "outfit.chefMaster.desc": ["+15% cash & +4 Mood boost", "收入+15%，每次行动心态+4", "收入+15%，每次行動心態+4", "収入+15%、気分+4", "수입 +15%, 기분 +4", "+15% دخل و+4 مزاج", "+15% ingresos y +4 Ánimo", "+15% gains et +4 Humeur", "+15% Einkommen & +4 Laune"],
    "outfit.coolShades.name": ["Legend Shades", "大佬墨镜皮衣", "大佬墨鏡皮衣", "レジェンドサングラス", "레전드 선글라스", "نظارة الأسطورة", "Gafas leyenda", "Lunettes légende", "Legenden-Sonnenbrille"],
    "outfit.coolShades.desc": ["+4 Mood & smug expression unlocked", "心态+4，解锁自信墨镜表情", "心態+4，解鎖自信墨鏡表情", "気分+4＆ドヤ顔解放", "기분 +4 및 자신감 표정 해금", "+4 مزاج وتعبير واثق", "+4 Ánimo y estilo único", "+4 Humeur et look cool", "+4 Laune & cooler Look"],

    # Items
    "item.instantNoodles.name": ["Cup Noodles", "深夜泡面", "深夜泡麵", "カップ麺", "컵라면", "نودلز فورية", "Fideos rápidos", "Nouilles instant.", "Instant-Nudeln"],
    "item.instantNoodles.desc": ["+24 Food, +4 Energy", "饱腹+24，精力+4", "飽腹+24，精力+4", "満腹+24、元気+4", "포만 +24, 체력 +4", "+24 شبع، +4 طاقة", "+24 Comida, +4 Energía", "+24 Faim, +4 Énergie", "+24 Hunger, +4 Energie"],
    "item.freshVeggies.name": ["Fresh Groceries", "新鲜菜篮", "新鮮菜籃", "新鮮食材セット", "신선 식재료", "خضار طازجة", "Verduras frescas", "Légumes frais", "Frisches Gemüse"],
    "item.freshVeggies.desc": ["+32 Food, +8 Energy, +6 Mood", "饱腹+32，精力+8，心态+6", "飽腹+32，精力+8，心態+6", "満腹+32、元気+8、気分+6", "포만 +32, 체력 +8, 기분 +6", "+32 شبع، +8 طاقة، +6 مزاج", "+32 Comida, +8 Energía", "+32 Faim, +8 Énergie", "+32 Hunger, +8 Energie"],
    "item.icedLatte.name": ["Iced Latte", "冰美式拿铁", "冰美式拿鐵", "アイスラテ", "아이스 라떼", "لاتيه مثلج", "Latte frío", "Latte glacé", "Eis-Latte"],
    "item.icedLatte.desc": ["+24 Energy, +10 Mood", "精力+24，心态+10", "精力+24，心態+10", "元気+24、気分+10", "체력 +24, 기분 +10", "+24 طاقة، +10 مزاج", "+24 Energía, +10 Ánimo", "+24 Énergie, +10 Humeur", "+24 Energie, +10 Laune"],
    "item.energyDrink.name": ["Neon Energy", "霓虹功能饮料", "霓虹功能飲料", "エナジードリンク", "에너지 드링크", "مشروب طاقة", "Bebida energética", "Boisson énerg.", "Energydrink"],
    "item.energyDrink.desc": ["+36 Energy, -3 Mood", "精力+36，心态-3", "精力+36，心態-3", "元気+36、気分-3", "체력 +36, 기분 -3", "+36 طاقة، -3 مزاج", "+36 Energía, -3 Ánimo", "+36 Énergie, -3 Humeur", "+36 Energie, -3 Laune"],
    "item.artisanPastry.name": ["Warm Croissant", "现烤羊角包", "現烤可頌", "焼きたてパン", "수제 크루아상", "كرواسون طازج", "Croissant artesanal", "Croissant chaud", "Frisches Croissant"],
    "item.artisanPastry.desc": ["+28 Food, +14 Mood", "饱腹+28，心态+14", "飽腹+28，心態+14", "満腹+28、気分+14", "포만 +28, 기분 +14", "+28 شبع، +14 مزاج", "+28 Comida, +14 Ánimo", "+28 Faim, +14 Humeur", "+28 Hunger, +14 Laune"],
    "item.catTreats.name": ["Tuna Cat Treats", "猫条罐头", "貓條罐頭", "猫用おやつ", "고양이 츄르", "مكافآت قطط", "Premios de gato", "Friandises chat", "Katzenleckerli"],
    "item.catTreats.desc": ["Gift for Mochi the cat!", "街猫大橘的最爱礼物", "街貓大橘的最愛禮物", "もちの大好物ギフト", "모찌가 제일 좋아하는 선물", "هدية مفضلة للقطة موتشي", "Regalo ideal para Mochi", "Cadeau favori de Mochi", "Lieblingsgeschenk für Mochi"],
    "item.vinylRecord.name": ["Lo-Fi Vinyl", "黑胶唱片", "黑膠唱片", "ローファイレコード", "로파이 바이닐", "أسطوانة موسيقى", "Vinilo Lo-Fi", "Vinyle Lo-Fi", "Lo-Fi-Schallplatte"],
    "item.vinylRecord.desc": ["Cozy gift for neighbors", "文艺感十足的社交礼物", "文藝感十足的社交禮物", "住人への素敵なギフト", "이웃에게 주기 좋은 선물", "هدية أنيقة للجيران", "Gran regalo vecinal", "Beau cadeau voisin", "Tolles Nachbargeschenk"],
    "item.sketchbook.name": ["Ink Sketchbook", "手绘速写本", "手繪速寫本", "スケッチブック", "드로잉 스케치북", "دفتر رسم", "Cuaderno de dibujo", "Carnet de croquis", "Skizzenbuch"],
    "item.sketchbook.desc": ["Mimi's favorite art gift!", "小美最爱的插画礼物", "小美最愛的插畫禮物", "ミミの大好物ギフト", "미미가 가장 좋아하는 선물", "هدية ميمي المفضلة", "Regalo favorito de Mimi", "Cadeau favori de Mimi", "Mimis Lieblingsgeschenk"],

    # Upgrades
    "upgrade.bedLv2.name": ["Cozy Wood Bed (Lv.2)", "实木双人床 (Lv.2)", "實木雙人床 (Lv.2)", "木製ベッド (Lv.2)", "원목 침대 (Lv.2)", "سرير خشبي (م.2)", "Cama madera (Nv.2)", "Lit en bois (Nv.2)", "Holzbett (St.2)"],
    "upgrade.bedLv2.desc": ["Better sleep recovery & +3 daily Mood", "睡眠更回精力，每日心态+3", "睡眠更回精力，每日心態+3", "睡眠回復UP・毎日気分+3", "수면 회복 증가 · 매일 기분 +3", "نوم أفضل و+3 مزاج يومياً", "Mejor descanso y +3 Ánimo", "Meilleur sommeil et +3 Humeur", "Besserer Schlaf & +3 Laune"],
    "upgrade.bedLv3.name": ["Cloud King Bed (Lv.3)", "云朵大床 (Lv.3)", "雲朵大床 (Lv.3)", "クラウドベッド (Lv.3)", "클라우드 침대 (Lv.3)", "سرير سحابي (م.3)", "Cama nube (Nv.3)", "Lit nuage (Nv.3)", "Wolkenbett (St.3)"],
    "upgrade.bedLv3.desc": ["Max rest recovery & +6 daily Mood", "满格回血睡眠，每日心态+6", "滿格回血睡眠，每日心態+6", "最高級睡眠・毎日気分+6", "최고급 수면 · 매일 기분 +6", "أقصى راحة و+6 مزاج يومياً", "Descanso máximo y +6 Ánimo", "Repos maximal et +6 Humeur", "Max. Erholung & +6 Laune"],
    "upgrade.deskLv2.name": ["Dual-Screen Desk (Lv.2)", "双屏创作桌 (Lv.2)", "雙屏創作桌 (Lv.2)", "デュアルモニター (Lv.2)", "듀얼 모니터 책상 (Lv.2)", "مكتب بشاشتين (م.2)", "Escritorio doble (Nv.2)", "Bureau double (Nv.2)", "Dual-Screen-Tisch (St.2)"],
    "upgrade.deskLv2.desc": ["+25% side-project income", "在家写代码/做视频收入+25%", "在家寫程式/做影片收入+25%", "副業収入+25%", "사이드 프로젝트 수입 +25%", "+25% دخل المشاريع الجانبية", "+25% ingresos freelance", "+25% revenus projets", "+25% Nebenprojekt-Erlös"],
    "upgrade.deskLv3.name": ["Creator Pro Rig (Lv.3)", "独立开发神机 (Lv.3)", "獨立開發神機 (Lv.3)", "最強制作PC (Lv.3)", "프로 크리에이터 PC (Lv.3)", "جهاز مبدعين (م.3)", "PC Pro (Nv.3)", "PC Créateur (Nv.3)", "Creator-PC (St.3)"],
    "upgrade.deskLv3.desc": ["+50% side income & +$25/day passive", "副业+50%，且每日躺赚+$25", "副業+50%，且每日躺賺+$25", "副業+50%＆毎日+$25不労所得", "부업 +50% · 매일 +$25 수익", "+50% جانبي و+$25 يومياً", "+50% freelance y +$25/día", "+50% projets et +25$/jour", "+50% Erlös & +25$/Tag"],
    "upgrade.kitchenLv2.name": ["Cast-Iron Wok Stove (Lv.2)", "猛火铁锅灶台 (Lv.2)", "猛火鐵鍋灶台 (Lv.2)", "中華鍋コンロ (Lv.2)", "무쇠 웍 화구 (Lv.2)", "موقد Wok حديدي (م.2)", "Cocina Wok (Nv.2)", "Cuisinière Wok (Nv.2)", "Wok-Herd (St.2)"],
    "upgrade.kitchenLv2.desc": ["Cooked meals restore +12 extra Food", "做饭更顶饱，解锁夜市摊位升级", "做飯更頂飽，解鎖夜市攤位升級", "自炊回復UP＆屋台免許解放", "요리 회복 증가 및 포장마차 해금", "وجبات أشبع وتفتح رخصة الكشك", "Mejor cocina y licencia", "Cuisine améliorée", "Bessere Mahlzeiten"],
    "upgrade.kitchenLv3.name": ["Gourmet Wok Bar (Lv.3)", "网红迷你小厨吧 (Lv.3)", "網紅迷你小廚吧 (Lv.3)", "グルメキッチン (Lv.3)", "고메 키친바 (Lv.3)", "مطبخ ذواقة (م.3)", "Cocina gourmet (Nv.3)", "Cuisine gourmet (Nv.3)", "Gourmet-Küche (St.3)"],
    "upgrade.kitchenLv3.desc": ["Huge meal recovery & +5 daily Mood", "顶级厨艺台，每日心态+5", "頂級廚藝台，每日心態+5", "満腹度大幅UP・毎日気分+5", "최고 요리 효율 · 매일 기분 +5", "شبع ممتاز و+5 مزاج يومياً", "Gran saciedad y +5 Ánimo", "Super repas et +5 Humeur", "Top-Küche & +5 Laune"],
    "upgrade.plantDecor.name": ["Monstera Plant", "龟背竹绿植", "龜背竹綠植", "モンステラ観葉植物", "몬스테라 화분", "نبتة زينة", "Planta Monstera", "Plante Monstera", "Monstera-Pflanze"],
    "upgrade.plantDecor.desc": ["Appears in your room · +4 daily Mood", "摆进你的出租屋 · 每日心态+4", "擺進你的出租屋 · 每日心態+4", "部屋に表示・毎日気分+4", "방에 배치 · 매일 기분 +4", "تظهر في غرفتك · +4 مزاج", "Decoración · +4 Ánimo/día", "Déco · +4 Humeur/jour", "Zimmerdeko · +4 Laune/Tag"],
    "upgrade.fairyLights.name": ["Warm Fairy Lights", "暖黄串灯", "暖黃串燈", "フェアリーライト", "감성 전구", "أضواء دافئة", "Luces cálidas", "Guirlande lumineuse", "Lichterkette"],
    "upgrade.fairyLights.desc": ["Lights up your studio · +5 daily Mood", "点亮房间氛围 · 每日心态+5", "點亮房間氛圍 · 每日心態+5", "部屋が温かく光る・毎日気分+5", "방 분위기 업 · 매일 기분 +5", "تضيء شقتك · +5 مزاج", "Ilumina tu estudio · +5 Ánimo", "Illumine le studio · +5 Humeur", "Erhellt dein Zimmer · +5 Laune"],
    "upgrade.vinylPlayer.name": ["Lo-Fi Vinyl Deck", "黑胶唱片机", "黑膠唱片機", "レコードプレーヤー", "턴테이블", "مشغل أسطوانات", "Tocadiscos", "Platine vinyle", "Plattenspieler"],
    "upgrade.vinylPlayer.desc": ["Cozy room music · +6 daily Mood", "随时听歌回血 · 每日心态+6", "隨時聽歌回血 · 每日心態+6", "部屋で音楽・毎日気分+6", "방 안 음악 · 매일 기분 +6", "موسيقى هادئة · +6 مزاج", "Música chill · +6 Ánimo", "Musique chill · +6 Humeur", "Musik im Zimmer · +6 Laune"],
    "upgrade.wokStallLicense.name": ["Wok Boss Stall License", "沃克炒锅正式招牌", "沃克炒鍋正式招牌", "ウォック屋台オーナー権", "워크 포장마차 사업자", "رخصة كشك Wok", "Licencia puesto Wok", "Licence stand Wok", "Wok-Stand-Lizenz"],
    "upgrade.wokStallLicense.desc": ["+$65/day passive & +35% Wok Toss pay!", "每日躺赚+$65，颠锅小游戏收入+35%！", "每日躺賺+$65，顛鍋小遊戲收入+35%！", "毎日+$65＆屋台報酬+35%！", "매일 +$65 & 웍 미니게임 +35%!", "+$65 يومياً و+35% أرباح القلي!", "+$65/día y +35% en Wok Toss", "+65$/j et +35% au Wok Toss", "+65$/Tag & +35% Wok-Gewinn"],
    "upgrade.indieStudioLease.name": ["Wok Indie Studio", "Wok 独立工作室", "Wok 獨立工作室", "インディースタジオ", "워크 인디 스튜디오", "استوديو Wok المستقل", "Estudio Indie Wok", "Studio Indé Wok", "Wok Indie-Studio"],
    "upgrade.indieStudioLease.desc": ["+$110/day passive · Path to Wok Legend!", "每日稳定分红+$110，迈向Wok宇宙传奇！", "每日穩定分紅+$110，邁向Wok宇宙傳奇！", "毎日+$110！伝説への最終段階", "매일 +$110 수익 · 전설로 가는 길!", "+$110 يومياً · طريق الأسطورة!", "+$110/día · Rumbo a Leyenda", "+110$/j · Vers la Légende", "+110$/Tag · Weg zur Legende"],

    # Actions
    "action.sleep.title": ["Sleep & Next Day", "睡觉到天亮", "睡覺到天亮", "寝て次の日へ", "잠자기 (다음 날)", "نوم لليوم التالي", "Dormir", "Dormir", "Schlafen"],
    "action.sleep.sub": ["Restore Energy · New Day", "回满精力 · 进入新一天", "回滿精力 · 進入新一天", "元気回復・翌日へ", "체력 회복 · 다음 날", "استعادة الطاقة · يوم جديد", "Recupera energía", "Récupère l'énergie", "Energie aufladen"],
    "action.cook.title": ["Cook Wok Meal", "铁锅做顿饭", "鐵鍋做頓飯", "自炊する", "직접 요리하기", "طبخ وجبة", "Cocinar", "Cuisiner", "Kochen"],
    "action.cook.sub": ["Fill Food · +Cooking XP", "省钱顶饱 · 涨厨艺", "省錢頂飽 · 漲廚藝", "満腹回復・料理XP", "포만 회복 · 요리 경험치", "شبع وخبرة طبخ", "Llena comida · +Cocina", "Nourrit · +Cuisine", "Sättigt · +Kochen"],
    "action.code.title": ["Side Project", "写代码/做视频", "寫程式/做影片", "副業制作", "사이드 프로젝트", "مشروع جانبي", "Proyecto indie", "Projet perso", "Nebenprojekt"],
    "action.code.sub": ["Earn $ · +Tech & Fame", "赚外快 · 涨编程与声望", "賺外快 · 漲程式與聲望", "稼ぐ・開発＆人気UP", "수익 · 개발 & 인지도", "ربح ومهارة تقنية", "Gana $ · +Tech", "Gagne $ · +Tech", "Verdienen · +Tech"],
    "action.chill.title": ["Lo-Fi Chill", "听歌摸鱼回心态", "聽歌摸魚回心態", "音楽でリラックス", "휴식하며 힐링", "استرخاء وموسيقى", "Relajarse", "Se détendre", "Entspannen"],
    "action.chill.sub": ["+Energy & ++Mood", "微回精力 · 心态大涨", "微回精力 · 心態大漲", "元気＆気分回復", "체력·기분 회복", "+طاقة و++مزاج", "+Energía y +Ánimo", "+Énergie et +Humeur", "+Energie & +Laune"],
    "action.mart.title": ["24h Mart Shift", "便利店兼职", "便利店兼職", "コンビニバイト", "편의점 알바", "مناوبة المتجر", "Turno tienda", "Service épicerie", "Markt-Schicht"],
    "action.mart.sub": ["Steady $ · +Charisma", "稳赚零花 · 涨社交", "穩賺零花 · 漲社交", "安定収入・社交XP", "안정 수익 · 사교 XP", "دخل ثابت وكاريزما", "Pago fijo · +Carisma", "Salaire fixe · +Charisme", "Fester Lohn · +Charisma"],
    "action.cafe.title": ["Bloomer Café", "阳光咖啡小坐", "陽光咖啡小坐", "カフェで一息", "카페 휴식", "مقهى بلومر", "Ir al café", "Pause café", "Ins Café gehen"],
    "action.cafe.sub": ["-$16 · +Energy & Mood", "花$16 · 回精力与心态", "花$16 · 回精力與心態", "-$16・元気＆気分UP", "-$16 · 체력·기분 업", "-$16 · طاقة ومزاج", "-$16 · Energía y Ánimo", "-16$ · Énergie et Humeur", "-16$ · Energie & Laune"],
    "action.gym.title": ["Iron Gym", "街头铁馆撸铁", "街頭鐵館撸鐵", "ジムで鍛える", "헬스장 운동", "تمرين النادي", "Entrenar", "Musculation", "Trainieren"],
    "action.gym.sub": ["-$10 · ++Fitness & Mood", "花$10 · 涨体能与心态", "花$10 · 漲體能與心態", "-$10・体力＆気分UP", "-$10 · 체력 단련", "-$10 · لياقة ومزاج", "-$10 · ++Fitness", "-10$ · ++Forme", "-10$ · ++Fitness"],
    "action.officeShift.title": ["Office Shift", "写字楼搬砖", "寫字樓搬磚", "デスク勤務", "오피스 근무", "دوام المكتب", "Turno oficina", "Journée bureau", "Büroschicht"],
    "action.officeShift.sub": ["High $ · +Tech XP", "高薪班次 · 涨技术", "高薪班次 · 漲技術", "高収入・開発XP", "높은 급여 · 개발 XP", "راتب عالٍ وخبرة", "Buen pago · +Tech", "Bon salaire · +Tech", "Guter Lohn · +Tech"],
    "action.officeOvertime.title": ["Crunch Overtime", "硬核加班冲刺", "硬核加班衝刺", "残業スプリント", "야근 스퍼트", "عمل إضافي", "Horas extra", "Heures sup.", "Überstunden"],
    "action.officeOvertime.sub": ["Big $$ · Heavy Energy", "超高奖金 · 很耗精力", "超高獎金 · 很耗精力", "大金獲得・疲労大", "큰 보너스 · 체력 소모", "مكافأة كبيرة · طاقة عالية", "Gran pago · Cansancio", "Gros gain · Fatigant", "Hoher Bonus · Hart"],
    "action.wokToss.title": ["Wok Toss Rush!", "亲自颠锅摆摊！", "親自顛鍋擺攤！", "中華鍋ミニゲーム！", "불맛 웍 미니게임!", "تحدي القلي السريع!", "¡Mini-juego Wok!", "Mini-jeu Wok !", "Wok-Minispiel!"],
    "action.wokToss.sub": ["15s 2D Game · 2x–3x $$", "15秒2D手感小游戏 · 赚翻", "15秒2D手感小遊戲 · 賺翻", "15秒アクションで爆稼ぎ", "15초 미니게임 · 대박 수익", "لعبة 15 ثانية · أرباح مضاعفة", "15s acción · 2x–3x $$", "15s action · 2x–3x $$", "15s Action · 2x–3x $$"],
    "action.quickStall.title": ["Quick Stall Shift", "轻松看摊收钱", "輕鬆看攤收錢", "サクッと屋台営業", "간편 포장마차 영업", "مناوبة سريعة", "Turno rápido", "Service rapide", "Schnelle Schicht"],
    "action.quickStall.sub": ["Instant $ · +Cooking", "一键出摊 · 涨厨艺", "一鍵出攤 · 漲廚藝", "即収入・料理XP", "바로 수익 · 요리 XP", "ربح سريع وخبرة طبخ", "Pago rápido · +Cocina", "Gain rapide · +Cuisine", "Sofort-Lohn · +Kochen"],
    "action.reflect.title": ["Night Reflection", "天台吹风放空", "天台吹風放空", "夜景を眺める", "옥상 야경 감상", "تأمل ليلي", "Reflexionar", "Méditer", "Nachdenken"],
    "action.reflect.sub": ["++Mood · Clear Stress", "心态大回血 · 聊人生", "心態大回血 · 聊人生", "気分大幅回復", "기분 대폭 회복", "++مزاج وراحة بال", "++Ánimo y calma", "++Humeur et calme", "++Laune & Ruhe"],
    "action.feedMochi.title": ["Pet & Feed Mochi", "撸街猫大橘", "撸街貓大橘", "もちを撫でる", "고양이 모찌 돌보기", "مداعبة القطة موتشي", "Acariciar a Mochi", "Caresser Mochi", "Mochi streicheln"],
    "action.feedMochi.sub": ["+Mood & Lucky Tip!", "治愈心态 · 偶尔叼来零钱", "治癒心態 · 偶爾叼來零錢", "癒し＆ラッキー小銭", "힐링 & 행운 보너스", "+مزاج ومكافأة حظ", "+Ánimo y suerte", "+Humeur et chance", "+Laune & Glücksfund"],

    # Mini-game
    "minigame.tapZone": ["TAP WHEN FOOD ENTERS GOLD ZONE!", "食材落进金框时点击颠锅！", "食材落進金框時點擊顛鍋！", "金枠に入ったらタップ！", "황금 구역에 들어올 때 탭!", "انقر عند دخول الطعام للمنطقة الذهبية!", "¡TOCA EN LA ZONA DORADA!", "TOUCHEZ DANS LA ZONE DORÉE !", "TIPPE IN DER GOLD-ZONE!"],

    # NPCs
    "npc.dusk.name": ["Dusk", "夜猫阿杜", "夜貓阿杜", "ダスク", "더스크", "داسك", "Dusk", "Dusk", "Dusk"],
    "npc.dusk.role": ["Rooftop Guitarist", "天台吉他手", "天台吉他手", "屋上のギタリスト", "옥상 기타리스트", "عازف السطح", "Guitarrista", "Guitariste", "Dach-Gitarrist"],
    "npc.dusk.perk": ["♥3: Deep rooftop chats boost extra Mood", "♥3 特权：深夜聊人生额外治愈心态", "♥3 特權：深夜聊人生額外治癒心態", "♥3特典：屋上トークの癒しUP", "♥3 혜택: 옥상 대화 힐링 강화", "♥3: أحاديث السطح ترفع المزاج أكثر", "♥3: Charlas nocturnas dan más ánimo", "♥3 : Plus d'humeur sur le toit", "♥3: Mehr Laune auf dem Dach"],
    "npc.dusk.line1": ["3 AM city lights hit different, huh?", "凌晨三点的城市灯光，总让人有点想写点什么。", "凌晨三點的城市燈光，總讓人有點想寫點什麼。", "午前3時の街灯って、なんか染みるよな。", "새벽 3시 불빛은 묘하게 마음을 울리지.", "أضواء الثالثة فجراً لها إحساس مختلف، أليس كذلك؟", "Las luces de las 3 AM se sienten distinto.", "Les lumières à 3h du mat' font réfléchir.", "Die Lichter um 3 Uhr nachts haben was."],
    "npc.dusk.line2": ["You're actually building something real here.", "看你每天折腾副业和炒锅，还真有点燃起来了。", "看你每天折騰副業和炒鍋，還真有點燃起來了。", "君、本当に自分の人生を作ってるな。", "매일 조금씩 나아가는 모습이 멋져.", "أنت تبني شيئاً حقيقياً هنا بالفعل.", "De verdad estás construyendo algo tuyo.", "Tu construis vraiment quelque chose ici.", "Du baust dir hier echt was auf."],
    "npc.dusk.line3": ["From doomer nights to bloomer dawns. Proud of you, bro.", "从深夜内耗到天亮出发，兄弟你真走出来了。", "從深夜內耗到天亮出發，兄弟你真走出來了。", "夜を越えて朝が来たな。誇らしいよ。", "긴 밤을 지나 아침을 맞았네. 자랑스러워.", "من ليالي التوتر إلى فجر مشرق. فخور بك!", "De noches grises a amaneceres brillantes.", "Des nuits sombres aux matins lumineux.", "Von dunklen Nächten zum hellen Morgen."],

    "npc.sunny.name": ["Sunny", "阳光小布", "陽光小布", "サニー", "써니", "ساني", "Sunny", "Sunny", "Sunny"],
    "npc.sunny.role": ["Bloomer Barista", "咖啡馆主理人", "咖啡館主理人", "カフェ店主", "카페 사장님", "باريستا المقهى", "Barista", "Barista", "Barista"],
    "npc.sunny.perk": ["♥3: +8 free Energy every morning!", "♥3 特权：每天早起自带精力+8！", "♥3 特權：每天早起自帶精力+8！", "♥3特典：毎朝元気+8ボーナス！", "♥3 혜택: 매일 아침 체력 +8!", "♥3: +8 طاقة مجانية كل صباح!", "♥3: +8 Energía gratis cada mañana", "♥3 : +8 Énergie chaque matin", "♥3: +8 Energie jeden Morgen"],
    "npc.sunny.line1": ["Fresh beans and a fresh start! Want a latte?", "刚磨好的豆子！新的一天从一杯热拿铁开始吧！", "剛磨好的豆子！新的一天從一杯熱拿鐵開始吧！", "挽きたての豆だよ！ラテはいかが？", "갓 내린 원두예요! 라떼 한 잔 어때요?", "قهوة طازجة وبداية جديدة! أتريد لاتيه؟", "¡Granos frescos y nuevo comienzo!", "Café frais et nouveau départ !", "Frischer Kaffee, neuer Start!"],
    "npc.sunny.line2": ["Your smile looks way brighter this week!", "你这周的状态比刚搬来的时候阳光多啦！", "你這週的狀態比剛搬來的時候陽光多啦！", "今週すごくいい顔してるね！", "이번 주 표정이 훨씬 밝아졌어요!", "ابتسامتك أشرق بكثير هذا الأسبوع!", "¡Tu sonrisa brilla más esta semana!", "Tu as l'air tellement plus radieux !", "Du strahlst diese Woche richtig!"],
    "npc.sunny.line3": ["House coffee's always on me for my favorite neighbor!", "我最喜欢的邻居，早安咖啡永远给你留一杯！", "我最喜歡的鄰居，早安咖啡永遠給你留一杯！", "一番のお気に入りさん、朝のコーヒーはサービスだよ！", "최고의 이웃! 모닝 커피는 늘 서비스예요!", "قهوة الصباح على حسابي دائماً لجاري المفضل!", "¡El café de la mañana corre por mi cuenta!", "Le café du matin est toujours offert !", "Der Morgenkaffee geht immer auf mich!"],

    "npc.giga.name": ["Giga", "卷王查德", "捲王查德", "ギガ", "기가", "غيغا", "Giga", "Giga", "Giga"],
    "npc.giga.role": ["Iron Gym Coach", "铁馆自律教练", "鐵館自律教練", "ジムトレーナー", "헬스 코치", "مدرب النادي", "Entrenador", "Coach sportif", "Gym-Coach"],
    "npc.giga.perk": ["♥3: Gym sessions give +5 bonus Mood", "♥3 特权：每次撸铁额外心态+5", "♥3 特權：每次撸鐵額外心態+5", "♥3特典：筋トレで追加気分+5", "♥3 혜택: 운동 시 추가 기분 +5", "♥3: التمرين يمنح +5 مزاج إضافي", "♥3: El gym da +5 Ánimo extra", "♥3 : +5 Humeur en salle", "♥3: +5 Extra-Laune im Gym"],
    "npc.giga.line1": ["Discipline beats motivation. Pick up the iron, king.", "自律比鸡血靠谱。来，先推两组卧推！", "自律比雞血靠譜。來，先推兩組臥推！", "継続は力なり。さあ、持ち上げよう。", "규율이 의욕을 이긴다. 오늘도 쇠질하자!", "الانضباط يهزم الحماس. هيا للتمرين يا بطل.", "La disciplina vence. ¡A entrenar!", "La discipline avant tout. À la barre !", "Disziplin schlägt Motivation. Los geht's!"],
    "npc.giga.line2": ["Posture's looking solid! Keep stacking small wins.", "体态挺拔多了！继续把每天的小胜利叠起来。", "體態挺拔多了！繼續把每天的小勝利疊起來。", "姿勢が良くなったな！小さな勝利を積もう。", "자세가 좋아졌어! 작은 승리를 쌓아가자.", "وقفتك أصبحت أقوى! واصل الانتصارات الصغيرة.", "¡Gran postura! Sigue sumando victorias.", "Belle posture ! Continue tes progrès.", "Starke Haltung! Weiter so!"],
    "npc.giga.line3": ["Absolute legend energy. Wok Street respects the grind.", "真正的强者气场！整条沃克街都服你。", "真正的強者氣場！整條沃克街都服你。", "本物のレジェンドだな。街中が認めている。", "완벽한 전설의 기운이야. 동네 모두가 인정해.", "طاقة أسطورية! الشارع كله يحترم اجتهادك.", "Energía de leyenda. Todo el barrio te respeta.", "Énergie de légende. Tout le quartier te respecte.", "Absolute Legende. Respekt!"],

    "npc.bomer.name": ["Bomer", "房东老伯", "房東老伯", "ボマー", "보머", "بومر", "Bomer", "Bomer", "Bomer"],
    "npc.bomer.role": ["Landlord & Mart Boss", "房东兼便利店老板", "房東兼便利店老闆", "大家＆店長", "집주인·사장님", "المالك وصاحب المتجر", "Casero y jefe", "Propriétaire", "Vermieter & Chef"],
    "npc.bomer.perk": ["♥3: Permanent 15% Rent Discount!", "♥3 特权：每周房租永久打 85 折！", "♥3 特權：每週房租永久打 85 折！", "♥3特典：毎週の家賃が永久15%OFF！", "♥3 혜택: 매주 월세 영구 15% 할인!", "♥3: خصم 15% دائم على الإيجار!", "♥3: ¡15% descuento permanente en alquiler!", "♥3 : -15% de loyer à vie !", "♥3: Dauerhaft 15% weniger Miete!"],
    "npc.bomer.line1": ["Back in my day rent was a nickel! Keep working hard, kid.", "我年轻那会儿房租才几块钱！好好干活，小伙子。", "我年輕那會兒房租才幾塊錢！好好幹活，小夥子。", "わしの若い頃は家賃も安かった！頑張れよ。", "내 젊은 시절엔 월세가 껌값이었는데! 열심히 해.", "في أيامي كان الإيجار رخيصاً! اجتهد يا بني.", "En mis tiempos era barato. ¡Trabaja duro!", "De mon temps c'était moins cher ! Courage !", "Früher war alles günstiger! Bleib dran!"],
    "npc.bomer.line2": ["You always pay on time and fry a mean wok. Not bad!", "房租按时交，颠锅也有两下子，不错嘛！", "房租按時交，顛鍋也有兩下子，不錯嘛！", "家賃もきっちり、鍋捌きも見事だな！", "월세도 제때 내고 요리 실력도 늘었네!", "تدفع بالموعد وتطبخ ببراعة. أحسنت!", "Pagas puntual y cocinas genial. ¡Bien!", "Loyer à l'heure et bon coup de wok !", "Pünktliche Miete und stark am Wok!"],
    "npc.bomer.line3": ["Consider yourself family. 15% off rent from now on!", "早就把你当自己人了，以后房租一律给你打八五折！", "早就把你當自己人了，以後房租一律給你打八五折！", "もう家族同然だ。家賃15%引きにしてやるよ！", "이제 가족이나 다름없어. 월세 15% 깎아주지!", "أنت من العائلة الآن. خصم 15% على الإيجار!", "Eres familia. ¡15% menos de alquiler!", "Tu es de la famille. -15% de loyer !", "Du gehörst zur Familie. 15% Rabatt!"],

    "npc.mimi.name": ["Mimi", "小美", "小美", "ミミ", "미미", "ميمي", "Mimi", "Mimi", "Mimi"],
    "npc.mimi.role": ["Indie Illustrator", "独立画师 & 博主", "獨立畫師 & 部落客", "イラストレーター", "인디 일러스트레이터", "رسامة مستقلة", "Ilustradora indie", "Illustratrice", "Indie-Zeichnerin"],
    "npc.mimi.perk": ["♥3: +40% Fame gain on all actions!", "♥3 特权：全渠道声望获取提升 40%！", "♥3 特權：全管道聲望獲取提升 40%！", "♥3特典：すべての人気獲得が+40%！", "♥3 혜택: 모든 인지도 획득 +40%!", "♥3: +40% شهرة في جميع الأنشطة!", "♥3: +40% Fama en todas las acciones", "♥3 : +40% de notoriété partout", "♥3: +40% Ruhm bei allen Aktionen"],
    "npc.mimi.line1": ["I love sketching Night Market folks. Hold that wok pose!", "我最喜欢画夜市里认真生活的人，保持这个颠锅姿势！", "我最喜歡畫夜市裡認真生活的人，保持這個顛鍋姿勢！", "屋台の人を描くのが好きなの。そのまま止まって！", "야시장 사람들을 그리는 게 좋아요. 그 포즈 그대로!", "أحب رسم أهل السوق الليلي. اثبت بهذه الوضعية!", "Me encanta dibujar el mercado. ¡Mantén la pose!", "J'adore dessiner le marché. Garde la pose !", "Ich zeichne gern den Nachtmarkt. Kurz stillhalten!"],
    "npc.mimi.line2": ["My followers went crazy over your Wok comic zine!", "我把你画进漫画小册子里，评论区全在问摊位在哪！", "我把你畫進漫畫小冊子裡，評論區全在問攤位在哪！", "君を描いたZINEがSNSで大バズりだよ！", "당신을 그린 만화가 SNS에서 난리 났어요!", "متابعوني أحبوا رسمتي لكشكك كثيراً!", "¡Mis seguidores aman tu cómic!", "Mes abonnés adorent ta BD !", "Meine Follower lieben deinen Comic!"],
    "npc.mimi.line3": ["Let's co-brand WokVerse merch together! We're unstoppable!", "一起联名出 Wok 宇宙周边吧，咱俩组合无敌！", "一起聯名出 Wok 宇宙周邊吧，咱倆組合無敵！", "コラボグッズ作ろう！私たち無敵だよ！", "워크버스 굿즈 같이 만들어요! 최고의 팀이야!", "لنصنع منتجات WokVerse معاً! لا شيء يوقفنا!", "¡Hagamos merch juntos! ¡Imparables!", "Créons du merch ensemble ! Inarrêtables !", "Lass uns zusammen Merch machen!"],

    "npc.wagie.name": ["Wagie", "码农阿卷", "碼農阿捲", "ウェイジー", "웨이지", "ويجي", "Wagie", "Wagie", "Wagie"],
    "npc.wagie.role": ["Cubicle Desk Buddy", "工位搭子", "工位搭子", "同僚エンジニア", "오피스 동료", "زميل المكتب", "Compañero oficina", "Collègue bureau", "Bürokollege"],
    "npc.wagie.perk": ["♥3: Shares funny gigs & office wisdom", "♥3 特权：工位吐槽减压、分享职场情报", "♥3 特權：工位吐槽減壓、分享職場情報", "♥3特典：職場の裏話を共有", "♥3 혜택: 오피스 꿀팁 공유", "♥3: يشاركك نصائح المكتب الطريفة", "♥3: Comparte consejos de oficina", "♥3 : Astuces de bureau", "♥3: Teilt Büro-Weisheiten"],
    "npc.wagie.line1": ["Another meeting that could've been a 2-line chat...", "又是一个两句话就能说完、非要开两小时的会……", "又是一個兩句話就能說完、非要開兩小時的會……", "またメール1通で済む会議だったよ…", "카톡 두 줄이면 끝날 회의를 두 시간째...", "اجتماع آخر كان يكفيه سطران في رسالة...", "Otra reunión que pudo ser un correo...", "Encore une réunion inutile...", "Noch ein Meeting für zwei Zeilen Text..."],
    "npc.wagie.line2": ["Wait, you're making real money at the Night Market?! Teach me!", "啥？你夜市摆摊赚得比加班费还多？！带带我！", "啥？你夜市擺攤賺得比加班費還多？！帶帶我！", "えっ、屋台の方が残業代より稼げるの！？", "어? 야시장 장사가 야근 수당보다 쏠쏠하다고?!", "هل تربح في السوق أكثر من العمل الإضافي؟ علمني!", "¿Ganas más en el mercado? ¡Enséñame!", "Tu gagnes plus au marché ? Montre-moi !", "Mehr Gewinn am Stand? Zeig mir wie!"],
    "npc.wagie.line3": ["If you open a Wok Studio, save me a desk by the window!", "等你独立工作室开张，记得靠窗给我留个工位！", "等你獨立工作室開張，記得靠窗給我留個工位！", "スタジオ開いたら窓際の席を予約させて！", "스튜디오 차리면 창가 자리 꼭 남겨둬!", "إن فتحت استوديو، احجز لي مكتباً بجانب النافذة!", "¡Guárdame un escritorio en tu estudio!", "Garde-moi un bureau près de la fenêtre !", "Halt mir im Studio einen Fensterplatz frei!"],

    "npc.mochi.name": ["Mochi", "街猫大橘", "街貓大橘", "もち", "모찌", "موتشي", "Mochi", "Mochi", "Mochi"],
    "npc.mochi.role": ["Alley Cat Boss", "天台大橘猫", "天台大橘貓", "屋上のボス猫", "옥상 치즈태비", "قطة السطح", "Gato del callejón", "Chat du toit", "Dachkatze"],
    "npc.mochi.perk": ["♥3: Purrs loudly & brings lucky coins", "♥3 特权：呼噜治愈力拉满，常带幸运小币", "♥3 特權：呼嚕治癒力拉滿，常帶幸運小幣", "♥3特典：ゴロゴロ癒し＆幸運のコイン", "♥3 혜택: 골골송 힐링 & 행운 동전", "♥3: خرخرة مهدئة وعملات حظ", "♥3: Ronroneo curativo y suerte", "♥3 : Ronronnements et chance", "♥3: Schnurren & Glücksmünzen"],
    "npc.mochi.line1": ["Mrrrow~ (stares calmly at your snacks)", "喵呜～（冷静地盯着你兜里的小零食）", "喵嗚～（冷靜地盯著你兜裡的小零食）", "にゃー（おやつをじっと見つめている）", "야옹~ (간식을 지그시 바라본다)", "مياو~ (تحدق بهدوء في وجبتك)", "Miau~ (mira tus snacks con calma)", "Miaou~ (fixe calmement tes snacks)", "Miau~ (starrt ruhig auf deine Snacks)"],
    "npc.mochi.line2": ["Purrrr... (kneads your hoodie gently)", "呼噜呼噜……（在你卫衣上轻轻踩奶）", "呼嚕呼嚕……（在你衛衣上輕輕踩奶）", "ゴロゴロ…（パーカーをふみふみ）", "골골골... (후드티에 꾹꾹이를 한다)", "خررر... (تتمسح بقميصك بلطف)", "Prrr... (amasa tu sudadera)", "Ronron... (pétrit ton sweat)", "Schnurr... (tretelt auf deinem Hoodie)"],
    "npc.mochi.line3": ["MEOW! ♥ (drops a shiny lucky coin at your feet)", "喵！！♥（把一枚亮晶晶的幸运硬币叼到你脚边）", "喵！！♥（把一枚亮晶晶的幸運硬幣叼到你腳邊）", "にゃん♥（ピカピカの幸運コインを足元に置いた）", "야옹! ♥ (반짝이는 행운 동전을 발앞에 놓았다)", "مياو! ♥ (تضع عملة حظ لامعة عند قدميك)", "¡MIAU! ♥ (deja una moneda de la suerte)", "MIAOU ! ♥ (dépose une pièce porte-bonheur)", "MIAU! ♥ (legt dir eine Glücksmünze hin)"],
    "npc.favoriteHint": ["Favorite gift: %@", "最喜欢的礼物：%@", "最喜歡的禮物：%@", "大好物：%@", "최애 선물: %@", "الهدية المفضلة: %@", "Regalo favorito: %@", "Cadeau favori : %@", "Lieblingsgeschenk: %@"],

    # Banners, Bubbles & Journal
    "banner.upgradeRequired": ["Prerequisite upgrade required!", "需要先解锁前置升级！", "需要先解鎖前置升級！", "前提アップグレードが必要です", "선행 업그레이드가 필요해요", "تحتاج إلى ترقية سابقة أولاً!", "¡Requiere mejora previa!", "Amélioration requise !", "Vorheriges Upgrade nötig!"],
    "banner.lowEnergy": ["Too tired! Sleep or grab coffee.", "太累啦！回出租屋睡一觉或喝杯咖啡吧。", "太累啦！回出租屋睡一覺或喝杯咖啡吧。", "疲れています！睡眠かコーヒーを。", "너무 피곤해요! 잠자거나 커피를 마셔요.", "متعب جداً! نم أو اشرب قهوة.", "¡Muy cansado! Duerme o toma café.", "Trop fatigué ! Dormez ou prenez un café.", "Zu müde! Schlaf oder trink Kaffee."],
    "banner.notEnoughCash": ["Not enough cash right now!", "存款还不够哦，先去赚点钱吧！", "存款還不夠哦，先去賺點錢吧！", "お金が足りません！", "보유 현금이 부족해요!", "لا يوجد مال كافٍ حالياً!", "¡No tienes suficiente dinero!", "Pas assez d'argent !", "Nicht genug Geld!"],
    "banner.noItemInBag": ["Item not in your bag.", "背包里没有这件物品。", "背包裡沒有這件物品。", "バッグにありません。", "가방에 없는 아이템입니다.", "العنصر غير موجود في الحقيبة.", "No está en tu bolsa.", "Absent de votre sac.", "Nicht in deiner Tasche."],
    "banner.wokTossResult": ["Wok Toss Score %d · Earned $%d!", "颠锅得分 %d · 狂赚 $%d！", "顛鍋得分 %d · 狂賺 $%d！", "鍋スコア%d・$%d獲得！", "웍 점수 %d · $%d 획득!", "نتيجة القلي %d · ربحت $%d!", "Puntos %d · ¡Ganaste $%d!", "Score %d · Gagné %d $ !", "Punkte %d · %d $ verdient!"],
    "banner.newDay": ["Good morning! Day %d begins.", "早安！第 %d 天开始了。", "早安！第 %d 天開始了。", "おはよう！%d日目スタート。", "좋은 아침! %d일차 시작.", "صباح الخير! بدأ اليوم %d.", "¡Buenos días! Día %d.", "Bonjour ! Jour %d.", "Guten Morgen! Tag %d."],
    "banner.giftFavorite": ["%@ loved it! Affinity +%d", "%@ 超喜欢！好感度 +%d", "%@ 超喜歡！好感度 +%d", "%@が大喜び！好感度+%d", "%@님이 감동! 호감도 +%d", "أحبها %@ كثيراً! الود +%d", "¡A %@ le encantó! +%d", "%@ a adoré ! +%d", "%@ liebt es! +%d"],
    "banner.giftNormal": ["Gifted %@ · Affinity +%d", "送给 %@ 成功 · 好感度 +%d", "送給 %@ 成功 · 好感度 +%d", "%@に渡した・好感度+%d", "%@님께 선물 · 호감도 +%d", "أهديت %@ · الود +%d", "Regalado a %@ · +%d", "Offert à %@ · +%d", "An %@ verschenkt · +%d"],
    "banner.bought": ["Bought %@!", "已购入 %@！", "已購入 %@！", "%@を購入！", "%@ 구매 완료!", "تم شراء %@!", "¡Compraste %@!", "%@ acheté !", "%@ gekauft!"],
    "banner.usedItem": ["Used %@!", "已享用 %@！", "已享用 %@！", "%@を使った！", "%@ 사용!", "تم استخدام %@!", "¡Usaste %@!", "%@ utilisé !", "%@ benutzt!"],
    "banner.equipped": ["Wearing %@!", "已换上 %@！", "已換上 %@！", "%@に着替えた！", "%@ 착용!", "ترتدي الآن %@!", "¡Ahora usas %@!", "Vous portez %@ !", "Du trägst jetzt %@!"],
    "banner.newLifeStarted": ["Welcome to a fresh life in WokVerse!", "新人生开启，欢迎回到 Wok 宇宙！", "新人生開啟，歡迎回到 Wok 宇宙！", "Wokユニバースで新生活開始！", "워크버스에서 새 인생 시작!", "مرحباً بحياة جديدة في عالم Wok!", "¡Nueva vida en WokVerse!", "Nouvelle vie dans WokVerse !", "Neues Leben in WokVerse!"],

    "bubble.needSleep": ["Need sleep or coffee...", "快没电了，想睡觉或来杯冰美式…", "快沒電了，想睡覺或來杯冰美式…", "眠い…コーヒーか睡眠が必要…", "배터리 방전... 잠이나 커피가 필요해...", "أحتاج نوماً أو قهوة...", "Necesito dormir o café...", "Besoin de dormir ou de café...", "Brauche Schlaf oder Kaffee..."],
    "bubble.lateNightTired": ["It's past midnight... time to head home.", "已经凌晨啦，该回出租屋睡一觉了。", "已經凌晨啦，該回出租屋睡一覺了。", "もう深夜だ…帰って寝よう。", "벌써 자정이 넘었네... 집에 가자.", "تجاوزنا منتصف الليل... وقت العودة.", "Es muy tarde... a casa a dormir.", "Il est tard... rentrons dormir.", "Es ist spät... ab nach Hause."],
    "bubble.lovedGift": ["Best gift ever!!", "天呐这是我最喜欢的！！", "天吶這是我最喜歡的！！", "最高すぎる！！ありがとう！", "최고의 선물이야!! 고마워!", "أفضل هدية على الإطلاق!!", "¡El mejor regalo!!", "Meilleur cadeau du monde !!", "Das beste Geschenk!!"],
    "bubble.thanksGift": ["Thanks a ton!", "谢谢你，太暖心了！", "謝謝你，太暖心了！", "ありがとう！嬉しいよ！", "정말 고마워요!", "شكراً جزيلاً لك!", "¡Muchas gracias!", "Merci beaucoup !", "Vielen Dank!"],

    "journal.welcome": ["Moved into Wok Street Studio with $140 and a big dream.", "揣着 $140 搬进沃克老街出租屋，新生活正式开始。", "揣著 $140 搬進沃克老街出租屋，新生活正式開始。", "$140を握りしめてウォック通りへ引っ越した。", "$140를 들고 워크 거리 원룸에 입주했다.", "انتقلت إلى شقة شارع Wok ومعي 140$ وحلم كبير.", "Me mudé al estudio con $140 y un gran sueño.", "Installé au studio avec 140 $ et un grand rêve.", "Mit 140 $ und großem Traum ins Studio gezogen."],
    "journal.passiveIncome": ["Business passive payout: +$%d!", "副业与产业每日自动入账 +$%d！", "副業與產業每日自動入帳 +$%d！", "不労所得 +$%d が振り込まれた！", "자동 사업 수익 +$%d 입금!", "دخل تلقائي من مشاريعك: +$%d!", "Ingreso pasivo diario: +$%d!", "Revenu passif quotidien : +%d $ !", "Passives Einkommen: +%d $!"],
    "journal.rentPaid": ["Paid weekly rent ($%d) to Bomer on time!", "按时给房东老伯交了本周房租（$%d）！", "按時給房東老伯交了本週房租（$%d）！", "ボマーに今週の家賃（$%d）を支払った！", "보머에게 이번 주 월세($%d) 완납!", "تم دفع الإيجار الأسبوعي ($%d) في موعده!", "¡Pagaste el alquiler semanal ($%d)!", "Loyer hebdomadaire payé (%d $) !", "Wochenmiete (%d $) pünktlich bezahlt!"],
    "journal.rentGrace": ["Short on $%d rent — Bomer accepted $%d & gave you grace.", "本周房租 $%d 差了一点，老伯先收了 $%d 宽限你几天。", "本週房租 $%d 差了一點，老伯先收了 $%d 寬限你幾天。", "家賃$%d不足。ボマーが$%dだけ受け取って猶予をくれた。", "월세 $%d 부족. 보머가 $%d만 받고 유예해 줬다.", "لم يكفِ الإيجار ($%d) — قبل بومر $%d وأمهلك.", "Faltó para el alquiler ($%d), Bomer aceptó $%d.", "Loyer de %d $ incomplet, Bomer accepte %d $.", "Miete (%d $) knapp – Bomer nahm %d $ an."],
    "journal.newOutfit": ["Picked up new style: %@!", "入手新穿搭：%@！", "入手新穿搭：%@！", "新しい服を入手：%@！", "새 스타일 획득: %@!", "حصلت على إطلالة جديدة: %@!", "¡Nuevo estilo: %@!", "Nouveau look : %@ !", "Neuer Style: %@!"],
    "journal.stageUp": ["Life Milestone reached: %@!", "人生阶段晋升：%@！", "人生階段晉升：%@！", "人生ランクアップ：%@！", "인생 단계 승급: %@!", "ترقية مرحلة الحياة: %@!", "¡Nuevo hito de vida: %@!", "Nouveau cap de vie : %@ !", "Lebens-Meilenstein: %@!"],
    "journal.skillUp": ["%@ leveled up to Lv.%d!", "%@ 提升到 Lv.%d！", "%@ 提升到 Lv.%d！", "%@がLv.%dにアップ！", "%@ 레벨 Lv.%d 달성!", "ارتقت مهارة %@ إلى المستوى %d!", "¡%@ subió a Nv.%d!", "%@ passe au niveau %d !", "%@ erreichte Stufe %d!"],

    # Shop, Bag, Settings sections
    "shop.tab.items": ["Items", "食物礼物", "食物禮物", "アイテム", "아이템", "عناصر", "Artículos", "Objets", "Artikel"],
    "shop.tab.upgrades": ["Upgrades", "房间产业", "房間產業", "アップグレード", "업그레이드", "ترقيات", "Mejoras", "Améliorations", "Upgrades"],
    "shop.tab.outfits": ["Outfits", "人物穿搭", "人物穿搭", "コーデ", "코디", "الأزياء", "Atuendos", "Tenues", "Outfits"],
    "shop.titleWithCash": ["Shop · $%d", "商店 · $%d", "商店 · $%d", "ショップ · $%d", "상점 · $%d", "المتجر · $%d", "Tienda · $%d", "Boutique · %d $", "Shop · %d $"],
    "section.skills": ["Core Skills", "核心技能", "核心技能", "スキル", "핵심 스킬", "المهارات", "Habilidades", "Compétences", "Fähigkeiten"],
    "section.neighbors": ["Wok Town Neighbors", "沃克镇街坊邻里", "沃克鎮街坊鄰里", "ウォック街の住人", "워크 타운 이웃들", "جيران حي Wok", "Vecinos de Wok", "Voisins de Wok", "Wok-Nachbarn"],
    "bag.emptyTitle": ["Your bag is empty", "背包空空如也", "背包空空如也", "バッグは空です", "가방이 비어 있어요", "حقيبتك فارغة", "Tu bolsa está vacía", "Votre sac est vide", "Deine Tasche ist leer"],
    "bag.emptyDesc": ["Buy snacks, coffee, or gifts from the Shop.", "去商店买点咖啡、食材或给邻居的礼物吧。", "去商店買點咖啡、食材或給鄰居的禮物吧。", "ショップでコーヒーやギフトを買おう。", "상점에서 커피나 선물을 구매해 보세요.", "اشترِ وجبات أو قهوة أو هدايا من المتجر.", "Compra comida, café o regalos en la Tienda.", "Achetez snacks, café ou cadeaux en boutique.", "Kaufe Snacks, Kaffee oder Geschenke im Shop."],
    "bag.giftHint": ["Gift to NPC", "可送给邻居", "可送給鄰居", "住人へ贈ろう", "이웃에게 선물", "هدية للجيران", "Regalo NPC", "Cadeau PNJ", "NPC-Geschenk"],
    "section.profile": ["Wok Profile", "人物档案", "人物檔案", "プロフィール", "프로필", "الملف الشخصي", "Perfil Wok", "Profil Wok", "Wok-Profil"],
    "settings.namePlaceholder": ["Your Wok name", "给你的 Wok 起个名字", "給你的 Wok 起個名字", "名前を入力", "캐릭터 이름", "اسم شخصيتك", "Tu nombre Wok", "Nom de votre Wok", "Dein Wok-Name"],
    "settings.statsSummary": ["Total Earned: $%d · Best Wok Toss: %d · Meals: %d", "累计收入 $%d · 最高颠锅 %d 分 · 做饭 %d 次", "累計收入 $%d · 最高顛鍋 %d 分 · 做飯 %d 次", "累計収入 $%d・最高鍋 %d・自炊 %d回", "총 수입 $%d · 최고 웍 %d점 · 요리 %d회", "إجمالي الدخل $%d · أفضل قلي %d · وجبات %d", "Ganado: $%d · Récord Wok: %d · Comidas: %d", "Gagné : %d $ · Record Wok : %d · Repas : %d", "Verdient: %d $ · Wok-Rekord: %d · Essen: %d"],
    "settings.sound": ["Sound Effects & Haptics", "音效与震动反馈", "音效與震動回饋", "効果音と振動", "효과음 및 진동", "المؤثرات الصوتية والاهتزاز", "Sonido y vibración", "Sons et vibrations", "Sound & Haptik"],
    "section.journal": ["Life Journal", "人生日记", "人生日記", "ライフ日記", "인생 일기", "يوميات الحياة", "Diario de vida", "Journal de vie", "Lebenstagebuch"],
    "section.about": ["Support & Data", "支持与存档", "支援與存檔", "サポート・データ", "지원 및 데이터", "الدعم والبيانات", "Soporte y datos", "Support et données", "Support & Daten"],
    "settings.support": ["Support Website (kuris.cloud)", "支持主页 (kuris.cloud)", "支援主頁 (kuris.cloud)", "サポートページ (kuris.cloud)", "지원 페이지 (kuris.cloud)", "صفحة الدعم (kuris.cloud)", "Sitio de soporte (kuris.cloud)", "Site d'assistance (kuris.cloud)", "Support-Seite (kuris.cloud)"],
    "settings.privacy": ["Privacy Policy", "隐私政策", "隱私政策", "プライバシーポリシー", "개인정보 처리방침", "سياسة الخصوصية", "Política de privacidad", "Politique de confidentialité", "Datenschutz"],
    "settings.resetLife": ["Start New Life", "重开新人生", "重開新人生", "最初からやり直す", "새 인생 시작", "بدء حياة جديدة", "Empezar nueva vida", "Nouvelle vie", "Neues Leben starten"],
    "settings.resetConfirmTitle": ["Start a fresh life?", "确定重开新人生吗？", "確定重開新人生嗎？", "新生活を最初から始めますか？", "새 인생을 시작할까요?", "هل تبدأ حياة جديدة؟", "¿Empezar de cero?", "Recommencer à zéro ?", "Neu anfangen?"],
    "settings.resetConfirmBody": ["Your current cash, room upgrades, and day counter will reset to Day 1.", "当前存款、房间升级与天数将重置回第 1 天。", "當前存款、房間升級與天數將重置回第 1 天。", "所持金・部屋・日数が1日目にリセットされます。", "현재 현금, 업그레이드, 일수가 1일차로 초기화됩니다.", "سيتم إعادة ضبط المال والترقيات واليوم إلى اليوم الأول.", "Tu dinero, mejoras y días volverán al Día 1.", "Votre argent, améliorations et jours reviendront au Jour 1.", "Geld, Upgrades und Tage werden auf Tag 1 zurückgesetzt."],

    # 8 Random Slice-of-Life Events
    "event.midnight.title": ["3 AM Inspiration", "凌晨三点的灵感暴击", "凌晨三點的靈感暴擊", "午前3時のひらめき", "새벽 3시의 영감", "إلهام الثالثة فجراً", "Inspiración a las 3 AM", "Inspiration à 3h du mat'", "Inspiration um 3 Uhr"],
    "event.midnight.body": ["Dusk texts you a half-baked indie game idea right as you're winding down.", "夜猫阿杜半夜给你发来一条神仙创意，问你要不要现在就记下来做原型。", "夜貓阿杜半夜給你發來一條神仙創意，問你要不要現在就記下來做原型。", "ダスクから深夜に面白いアプリ案が届いた。", "더스크가 새벽에 기발한 아이디어 메모를 보내왔다.", "أرسل لك داسك فكرة مشروع رائعة في منتصف الليل.", "Dusk te envía una idea brillante de madrugada.", "Dusk t'envoie une idée géniale tard le soir.", "Dusk schickt dir nachts eine geniale Idee."],
    "event.midnight.c1": ["Jot it down & prototype (+Tech, +Fame)", "立刻记下来画原型 (+编程, +声望)", "立刻記下來畫原型 (+程式, +聲望)", "すぐ試作する (+開発・人気)", "바로 프로토타입 작성 (+개발·인지도)", "دوّنها واصنع نموذجاً (+تقنية وشهرة)", "Prototipar ahora (+Tech, +Fama)", "Prototyper (+Tech, +Notoriété)", "Sofort skizzieren (+Tech, +Ruhm)"],
    "event.midnight.o1": ["You sketched a killer prototype before bed!", "睡前赶出了一份绝妙原型，思路彻底打开！", "睡前趕出了一份絕妙原型，思路徹底打開！", "最高のプロトタイプができた！", "멋진 프로토타입을 완성했다!", "صنعت نموذجاً مذهلاً قبل النوم!", "¡Creaste un gran prototipo!", "Super prototype créé avant de dormir !", "Du hast einen starken Prototyp entworfen!"],
    "event.midnight.c2": ["Save it for tomorrow & rest (++Energy)", "明天再说，先好好睡觉 (++精力)", "明天再說，先好好睡覺 (++精力)", "明日にしてぐっすり寝る (++元気)", "내일 하고 푹 자기 (++체력)", "احفظها للغد ونم جيداً (++طاقة)", "Guardar para mañana (++Energía)", "Dormir d'abord (++Énergie)", "Morgen weiter, erst schlafen (++Energie)"],
    "event.midnight.o2": ["Smart call. You woke up feeling refreshed!", "明智之举！睡了个好觉，状态满格。", "明智之舉！睡了個好覺，狀態滿格。", "正解！スッキリ目覚めた。", "현명한 선택! 개운하게 일어났다.", "قرار ذكي! استيقظت بنشاط تام.", "¡Buena decisión! Descansaste genial.", "Sage décision ! Réveil en pleine forme.", "Kluge Wahl! Frisch ausgeschlafen."],

    "event.wokcoin.title": ["WokCoin Hype Group", "群友喊你梭哈 WokCoin", "群友喊你梭哈 WokCoin", "WokCoin急騰の噂", "워크코인 떡상 찌라시", "ضجة عملة WokCoin", "Fiebre de WokCoin", "Folie WokCoin", "WokCoin-Hype"],
    "event.wokcoin.body": ["Wagie whispers that 'WokCoin' is definitely going to the moon tonight.", "码农阿卷神秘兮兮地拉你进群，说今晚 WokCoin 绝对起飞。", "碼農阿捲神秘兮兮地拉你進群，說今晚 WokCoin 絕對起飛。", "ウェイジーが「WokCoinが今夜爆上げする」と囁いた。", "웨이지가 오늘 밤 워크코인이 화성 간다고 속삭였다.", "يهمس لك ويجي أن عملة WokCoin سترتفع الليلة.", "Wagie jura que WokCoin subirá a la luna hoy.", "Wagie jure que WokCoin va exploser ce soir.", "Wagie flüstert, dass WokCoin heute durchstartet."],
    "event.wokcoin.c1": ["Skip the hype & treat yourself (+$25 saved)", "稳住不接盘，顺手卖杯咖啡赚 $25", "穩住不接盤，順手賣杯咖啡賺 $25", "スルーして堅実に稼ぐ (+$25)", "거르고 안전하게 소소한 수익 (+$25)", "تجاهل الضجة ووفر أموالك (+$25)", "Ignorar y ganar $25 seguro", "Ignorer et gagner 25 $", "Ignorieren & 25 $ sichern"],
    "event.wokcoin.o1": ["It crashed 90% an hour later. Dodged a bullet!", "一小时后暴跌 90%，你优雅避坑还赚了一笔！", "一小時後暴跌 90%，你優雅避坑還賺了一筆！", "1時間後に大暴落。危機一髪！", "1시간 뒤 90% 폭락! 완벽하게 피했다!", "انهارت العملة بعد ساعة. نجوت بذكاء!", "¡Se desplomó en una hora! Te salvaste.", "Elle s'est effondrée ! Bien joué !", "Eine Stunde später abgestürzt! Glück gehabt!"],
    "event.wokcoin.c2": ["Toss $40 in for the meme (-$40, ++Fame)", "花 $40 买个段子素材 (-$40, ++声望)", "花 $40 買個段子素材 (-$40, ++聲望)", "ネタに$40突っ込む (-$40・人気UP)", "밈 소재로 $40 투자 (-$40·인지도)", "جرّب بـ 40$ للطرفة (-$40 وشهرة)", "Invertir $40 por el meme", "Miser 40 $ pour la blague", "40 $ fürs Meme riskieren"],
    "event.wokcoin.o2": ["Lost $40, but your reaction video went semi-viral!", "亏了 $40，但你的吐槽视频爆了小热门！", "虧了 $40，但你的吐槽影片爆了小熱門！", "$40失ったがネタ動画がプチバズり！", "$40는 잃었지만 썰 영상이 떡상했다!", "خسرت 40$ لكن قصتك أصبحت مشهورة!", "Perdiste $40 pero tu historia se hizo viral.", "40 $ perdus, mais votre vidéo a cartonné !", "40 $ weg, aber dein Video ging viral!"],

    "event.vlog.title": ["Food Vlogger Visits!", "美食探店博主路过！", "美食探店部落客路過！", "グルメ系配信者が来店！", "맛집 유튜버 방문!", "مدوّن طعام يزورك!", "¡Visita de vlogger!", "Un vlogueur food passe !", "Food-Vlogger zu Besuch!"],
    "event.vlog.body": ["Mimi brings a street-food vlogger right up to your Wok stall with cameras rolling!", "小美带着一位探店博主架着相机冲到你的炒锅摊前，全场围观！", "小美帶著一位探店部落客架著相機衝到你的炒鍋攤前，全場圍觀！", "ミミが人気グルメ配信者を屋台に連れてきた！", "미미가 인기 맛집 유튜버를 포장마차로 데려왔다!", "أحضرت ميمي مدوّن طعام بكاميراته إلى كشكك!", "¡Mimi trae un vlogger famoso a tu puesto!", "Mimi amène un vlogueur devant ton stand !", "Mimi bringt einen Food-Vlogger zu deinem Stand!"],
    "event.vlog.c1": ["Full flame wok show! (+$110, ++Fame)", "猛火颠锅秀绝活！ (+$110, ++声望)", "猛火顛鍋秀絕活！ (+$110, ++聲望)", "炎の鍋パフォーマンス！ (+$110・人気)", "불쇼 웍질 퍼포먼스! (+$110·인지도)", "عرض قلي ناري! (+$110 وشهرة)", "¡Show de fuego! (+$110, +Fama)", "Show enflammé ! (+110 $, +Notoriété)", "Flammenshow! (+110 $, +Ruhm)"],
    "event.vlog.o1": ["The golden flame clip hit 100k views! Huge tips!", "猛火出锅片段直接破十万播放，打赏爆棚！", "猛火出鍋片段直接破十萬播放，打賞爆棚！", "炎の映像が10万再生！大繁盛！", "불쇼 영상 10만 뷰 돌파! 팁 대박!", "حقق المقطع 100 ألف مشاهدة وأرباحاً رائعة!", "¡El video se hizo viral! Gran propina.", "La vidéo cartonne ! Énormes pourboires !", "Der Clip ging viral! Riesiges Trinkgeld!"],
    "event.vlog.c2": ["Serve a chill classic plate (+$45, +Mood)", "淡定炒一盘招牌蛋炒饭 (+$45, +心态)", "淡定炒一盤招牌蛋炒飯 (+$45, +心態)", "落ち着いて定番の一皿 (+$45・気分)", "담백하게 시그니처 볶음밥 (+$45)", "قدّم طبقاً كلاسيكياً بهدوء (+$45)", "Plato clásico tranquilo (+$45)", "Plat classique relax (+45 $)", "Klassisch entspannt (+45 $)"],
    "event.vlog.o2": ["They praised the authentic cozy street flavor!", "博主狂夸你家是整条老街最有烟火气的炒饭！", "部落客狂誇你家是整條老街最有煙火氣的炒飯！", "「これぞ本物の味！」と大絶賛！", "진정한 동네 맛집이라며 극찬했다!", "أثنوا على الطعم الأصيل الدافئ!", "¡Elogiaron el sabor auténtico!", "Ils ont adoré la saveur authentique !", "Sie lobten den authentischen Geschmack!"],

    "event.bomer.title": ["Bomer Needs a Hand", "房东老伯找你搭把手", "房東老伯找你搭把手", "ボマーのお手伝い", "보머의 부탁", "بومر يحتاج مساعدة", "Bomer pide ayuda", "Bomer a besoin d'aide", "Bomer braucht Hilfe"],
    "event.bomer.body": ["Bomer's noodle crates arrived early at 24h Mart and his back is acting up.", "便利店进货的几大箱面粉提前到了，房东老伯腰酸搬不动。", "便利店進貨的幾大箱麵粉提前到了，房東老伯腰痠搬不動。", "店の荷物が早く届き、ボマーが腰を痛めている。", "마트 물건이 일찍 왔는데 보머가 허리가 아프다.", "وصلت الصناديق مبكراً وبومر يعاني من ألم الظهر.", "Llegaron las cajas temprano y a Bomer le duele la espalda.", "Les cartons sont arrivés tôt et Bomer a mal au dos.", "Kisten kamen zu früh und Bomer hat Rücken."],
    "event.bomer.c1": ["Haul the crates like a champ (+$85, +Fitness)", "一口气全搬完 (+$85, +体能)", "一口氣全搬完 (+$85, +體能)", "一気に運び切る (+$85・体力)", "한 번에 번쩍 옮기기 (+$85·체력)", "انقل الصناديق بقوة (+$85 ولياقة)", "Cargar todo (+$85, +Fitness)", "Tout porter (+85 $, +Forme)", "Alles schleppen (+85 $, +Fitness)"],
    "event.bomer.o1": ["Bomer slipped you $85 and called you reliable!", "老伯塞给你 $85，直夸你是靠谱小伙！", "老伯塞給你 $85，直誇你是靠譜小夥！", "ボマーから$85のお礼をもらった！", "보머가 $85를 쥐여주며 든든하다고 칭찬했다!", "أعطاك بومر 85$ وأثنى على شهامتك!", "¡Bomer te dio $85 por la ayuda!", "Bomer te donne 85 $ pour le coup de main !", "Bomer gibt dir 85 $ Dankeschön!"],
    "event.bomer.c2": ["Brew tea & organize stock (+$20, +Charisma)", "一起泡茶慢慢理货 (+$20, +社交)", "一起泡茶慢慢理貨 (+$20, +社交)", "お茶を淹れて整理 (+$20・社交)", "차 마시며 천천히 정리 (+$20)", "أعدّ الشاي ورتّب البضاعة (+$20)", "Té y ordenar juntos (+$20)", "Thé et rangement (+20 $)", "Tee & gemeinsam sortieren (+20 $)"],
    "event.bomer.o2": ["Great stories from old Wok Street and $20 for lunch!", "听老伯讲了一堆老街往事，还拿了 $20 饭钱！", "聽老伯講了一堆老街往事，還拿了 $20 飯錢！", "昔の街の話を聞いて$20もらった！", "동네 옛날이야기도 듣고 $20도 받았다!", "قصص رائعة عن الشارع و20$ للغداء!", "¡Buenas historias y $20 para almorzar!", "Belles histoires et 20 $ pour déjeuner !", "Tolle Geschichten und 20 $!"],

    "event.mochi.title": ["Mochi's Mystery Drop", "大橘叼来一张刮刮乐", "大橘叼來一張刮刮樂", "もちの幸運プレゼント", "모찌의 행운 선물", "هدية موتشي الغامضة", "Regalo de Mochi", "Cadeau de Mochi", "Mochis Fundstück"],
    "event.mochi.body": ["Mochi trots up on the rooftop holding an unscratched corner-store lucky ticket!", "天台大橘迈着猫步走过来，嘴里叼着一张没刮开的便利店幸运券！", "天台大橘邁著貓步走過來，嘴裡叼著一張沒刮開的便利店幸運券！", "もちが未削りのスクラッチくじを咥えてきた！", "모찌가 안 긁은 행운 복권을 물고 왔다!", "أحضرت موتشي تذكرة حظ غير مخدوشة!", "¡Mochi trae un boleto de la suerte!", "Mochi apporte un ticket à gratter !", "Mochi bringt ein Rubbellos vorbei!"],
    "event.mochi.c1": ["Scratch the ticket! (+$90, ++Mood)", "马上刮开看看！ (+$90, ++心态)", "馬上刮開看看！ (+$90, ++心態)", "今すぐ削る！ (+$90・気分)", "바로 긁어보기! (+$90·기분)", "اخدش التذكرة الآن! (+$90 ومزاج)", "¡Raspar boleto! (+$90, +Ánimo)", "Gratter le ticket ! (+90 $)", "Sofort rubbeln! (+90 $, +Laune)"],
    "event.mochi.o1": ["JACKPOT! $90 instant prize! Mochi is a luck magnet!", "中奖啦！喜提 $90！大橘果然是招财猫！", "中獎啦！喜提 $90！大橘果然是招財貓！", "大当たり！$90ゲット！幸運の猫だ！", "당첨! $90 획득! 역시 복덩이 고양이!", "فوز رائع! 90$ فوراً! موتشي جالبة للحظ!", "¡PREMIO! ¡$90! Mochi trae suerte.", "GAGNÉ ! 90 $ ! Mochi porte bonheur !", "GEWONNEN! 90 $! Mochi bringt Glück!"],
    "event.mochi.c2": ["Buy Mochi a royal tuna feast (-$15, +++Mood)", "先给大橘买顿豪华金枪鱼大餐 (-$15, +++心态)", "先給大橘買頓豪華鮪魚大餐 (-$15, +++心態)", "もちに豪華ツナをご馳走 (-$15・大癒し)", "모찌에게 최고급 참치 대접 (-$15·힐링)", "اشترِ لموتشي وليمة تونة (-$15 ومزاج عالٍ)", "Banquete para Mochi (-$15, ++Ánimo)", "Festin pour Mochi (-15 $, ++Humeur)", "Festmahl für Mochi (-15 $, ++Laune)"],
    "event.mochi.o2": ["Mochi purred so loud the whole rooftop smiled!", "大橘呼噜声响彻天台，你的烦恼瞬间清零！", "大橘呼嚕聲響徹天台，你的煩惱瞬間清零！", "もちのゴロゴロ音で悩みも吹き飛んだ！", "모찌의 골골송에 스트레스가 싹 사라졌다!", "خرخرت موتشي بسعادة واختفى كل توترك!", "¡Mochi ronroneó feliz y te alegró el día!", "Mochi a ronronné de bonheur !", "Mochi schnurrte laut – pure Freude!"],

    "event.sunny.title": ["Café Latte Pop-Up", "阳光咖啡新品试喝", "陽光咖啡新品試喝", "カフェ新作試飲会", "카페 신메뉴 시음회", "تذوق قهوة جديدة", "Cata en el café", "Dégustation au café", "Kaffee-Verkostung"],
    "event.sunny.body": ["Sunny is testing a caramel oat latte and waving you inside Bloomer Café.", "阳光小布正在研发焦糖燕麦拿铁，热情招手叫你进店试喝。", "陽光小布正在研發焦糖燕麥拿鐵，熱情招手叫你進店試喝。", "サニーが新作ラテの試飲に招いてくれた。", "써니가 신메뉴 라떼 시음에 초대했다.", "يدعوك ساني لتجربة لاتيه الكراميل الجديد.", "Sunny te invita a probar su nuevo latte.", "Sunny t'invite à goûter un nouveau latte.", "Sunny lädt dich zur Latte-Probe ein."],
    "event.sunny.c1": ["Sip & give tasting notes (++Energy, +Food)", "细细品尝给建议 (++精力, +饱腹)", "細細品嚐給建議 (++精力, +飽腹)", "試飲して感想を伝える (++元気・満腹)", "맛보고 피드백 주기 (++체력·포만)", "تذوق وأعطِ رأيك (++طاقة وشبع)", "Probar y opinar (++Energía)", "Goûter et conseiller (++Énergie)", "Probieren & Feedback (++Energie)"],
    "event.sunny.o1": ["Heavenly! Free pastry and full caffeine recharge!", "太好喝了！还顺便白嫖了一块现烤羊角包！", "太好喝了！還順便白嫖了一塊現烤可頌！", "最高！パンもサービスしてくれた！", "최고의 맛! 갓 구운 빵도 서비스로 받았다!", "لذيذة جداً! مع معجنات مجانية وطاقة كاملة!", "¡Delicioso! Energía y pan gratis.", "Délicieux ! Plein d'énergie !", "Köstlich! Volle Energie!"],
    "event.sunny.c2": ["Help cover the lunch rush (+$65, +Charisma)", "顺手帮忙顶一下午高峰 (+$65, +社交)", "順手幫忙頂一下午高峰 (+$65, +社交)", "ランチタイムを手伝う (+$65・社交)", "점심 피크 타임 돕기 (+$65·사교)", "ساعد في وقت الذروة (+$65 وكاريزما)", "Ayudar en hora pico (+$65)", "Aider au coup de feu (+65 $)", "Beim Ansturm helfen (+65 $)"],
    "event.sunny.o2": ["Great teamwork! Sunny split the tip jar with you.", "配合超默契！小布把小费罐分了你一半。", "配合超默契！小布把小費罐分了你一半。", "抜群のチームワーク！チップを分けてくれた。", "환상의 호흡! 팁을 넉넉히 나눠줬다.", "عمل جماعي رائع! تقاسم ساني الإكراميات معك.", "¡Gran equipo! Compartieron las propinas.", "Super équipe ! Pourboires partagés.", "Starkes Team! Trinkgeld geteilt."],

    "event.giga.title": ["Street Pull-Up Challenge", "街头单杠挑战赛", "街頭單槓挑戰賽", "懸垂チャレンジ", "철봉 챌린지", "تحدي العقلة", "Reto de dominadas", "Défi tractions", "Klimmzug-Challenge"],
    "event.giga.body": ["Giga is hosting an impromptu pull-up contest outside Iron Gym!", "查德在铁馆门口搞起了临时引体向上挑战赛，围观群众起哄叫你上！", "查德在鐵館門口搞起了臨時引體向上挑戰賽，圍觀群眾起哄叫你上！", "ギガがジム前で懸垂大会を開催中！", "기가가 헬스장 앞에서 즉석 철봉 대회를 열었다!", "يقيم غيغا تحدياً رياضياً أمام النادي!", "¡Giga organiza un reto frente al gym!", "Giga lance un défi devant la salle !", "Giga startet eine Challenge vor dem Gym!"],
    "event.giga.c1": ["Go all out! (+$40, ++Fitness, +Fame)", "全力以赴拉爆它！ (+$40, ++体能, +声望)", "全力以赴拉爆它！ (+$40, ++體能, +聲望)", "全力を出し切る！ (+$40・体力・人気)", "전력으로 도전! (+$40·체력·인지도)", "ابذل قصارى جهدك! (+$40 ولياقة)", "¡Darlo todo! (+$40, ++Fitness)", "Tout donner ! (+40 $, ++Forme)", "Alles geben! (+40 $, ++Fitness)"],
    "event.giga.o1": ["Crowd went wild! Won $40 prize & mad respect!", "全场欢呼！拿下 $40 奖金和查德的点头认可！", "全場歡呼！拿下 $40 獎金和查德的點頭認可！", "大歓声！賞金$40と尊敬を勝ち取った！", "관중 환호! 상금 $40와 박수갈채!", "هتف الجميع! ربحت 40$ واحترام الحي!", "¡El público aplaude! Ganaste $40.", "La foule acclame ! 40 $ gagnés !", "Jubel! 40 $ Preisgeld gewonnen!"],
    "event.giga.c2": ["Do light stretching & cheer (+Energy, +Mood)", "做做拉伸当气氛组 (+精力, +心态)", "做做拉伸當氣氛組 (+精力, +心態)", "軽くストレッチして応援 (+元気・気分)", "가볍게 스트레칭하며 응원 (+체력)", "تمدد بلطف وشجّع (+طاقة ومزاج)", "Estirar y animar (+Energía)", "S'étirer et encourager (+Énergie)", "Dehnen & anfeuern (+Energie)"],
    "event.giga.o2": ["Good vibes only — your shoulders feel way looser!", "氛围超好，顺便把僵硬的肩膀也拉松了！", "氛圍超好，順便把僵硬的肩膀也拉鬆了！", "いい雰囲気で肩もスッキリ！", "분위기 최고! 뭉친 어깨도 풀렸다.", "أجواء جميلة وشعرت براحة في كتفيك!", "¡Buena vibra y cuerpo relajado!", "Bonne ambiance et épaules détendues !", "Gute Stimmung und lockere Schultern!"],

    "event.rain.title": ["Drizzle & Acoustic Strings", "小雨与街头吉他", "小雨與街頭吉他", "小雨の弾き語り", "보슬비와 거리 버스킹", "رذاذ وموسيقى الشارع", "Lluvia y guitarra", "Pluie et guitare", "Nieselregen & Gitarre"],
    "event.rain.body": ["Warm rain starts falling under the neon awning as Dusk tunes his guitar.", "霓虹雨棚下飘起微凉小雨，阿杜正调着木吉他准备即兴弹唱。", "霓虹雨棚下飄起微涼小雨，阿杜正調著木吉他準備即興彈唱。", "ネオンの下で小雨が降り、ダスクがギターを奏でる。", "네온 아래 보슬비가 내리고 더스크가 기타를 잡았다.", "بدأ المطر الخفيف بينما يعزف داسك على الغيتار.", "Llueve suavemente mientras Dusk afina su guitarra.", "Une pluie douce tombe et Dusk accorde sa guitare.", "Sanfter Regen fällt, Dusk stimmt die Gitarre."],
    "event.rain.c1": ["Jam along with percussion (+$55, ++Mood)", "拿铁勺打节奏一起合奏 (+$55, ++心态)", "拿鐵勺打節奏一起合奏 (+$55, ++心態)", "リズムを合わせて共演 (+$55・気分)", "리듬 맞춰 즉석 합주 (+$55·기분)", "شارك بالإيقاع معاً (+$55 ومزاج)", "Tocar juntos (+$55, ++Ánimo)", "Jouer ensemble (+55 $, ++Humeur)", "Zusammen jammen (+55 $, ++Laune)"],
    "event.rain.o1": ["Passersby tossed $55 in the case! Pure magic.", "路人听入迷往琴盒里塞了 $55，今晚简直像电影！", "路人聽入迷往琴盒裡塞了 $55，今晚簡直像電影！", "通行人から$55の投げ銭！映画みたいな夜だ。", "행인들이 $55를 넣어줬다! 영화 같은 밤.", "ألقى المارة 55$! كانت أمسية ساحرة.", "¡Los vecinos dejaron $55! Noche mágica.", "Les passants donnent 55 $ ! Magique.", "Passanten gaben 55 $! Magischer Abend."],
    "event.rain.c2": ["Listen quietly under the awning (+Energy, +Mood)", "安静听完一整首 (+精力, +心态)", "安靜聽完一整首 (+精力, +心態)", "静かに耳を傾ける (+元気・気分)", "조용히 끝까지 감상 (+체력·기분)", "استمع بهدوء تحت المظلة (+طاقة ومزاج)", "Escuchar tranquilo (+Energía)", "Écouter calmement (+Énergie)", "Ruhig zuhören (+Energie)"],
    "event.rain.o2": ["The lo-fi rain melody washed all your stress away.", "雨声配木吉他，所有焦虑都被温柔洗掉了。", "雨聲配木吉他，所有焦慮都被溫柔洗掉了。", "雨音とギターが疲れを癒してくれた。", "빗소리와 기타 선율이 피로를 씻어줬다.", "غسل لحن المطر كل تعبك وتوترك.", "La melodía de la lluvia borró tu estrés.", "La mélodie de la pluie apaise tout.", "Regen und Gitarre lösten allen Stress."],
}


def build_xcstrings(mapping_dict):
    strings = {}
    for key, values in sorted(mapping_dict.items()):
        locs = {}
        if isinstance(values, dict):
            for loc in LOCALES:
                locs[loc] = {"stringUnit": {"state": "translated", "value": values[loc]}}
        else:
            assert len(values) == len(LOCALES), f"Key {key} expected {len(LOCALES)} translations, got {len(values)}"
            for loc, val in zip(LOCALES, values):
                locs[loc] = {"stringUnit": {"state": "translated", "value": val}}
        strings[key] = {
            "extractionState": "manual",
            "localizations": locs,
        }
    return {
        "sourceLanguage": "en",
        "strings": strings,
        "version": "1.0",
    }


def main():
    info_path = ROOT / "WokVerse/InfoPlist.xcstrings"
    loc_path = ROOT / "WokVerse/Localizable.xcstrings"

    info_path.write_text(json.dumps(build_xcstrings(INFO_PLIST_STRINGS), ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    loc_path.write_text(json.dumps(build_xcstrings(TRANSLATIONS), ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Generated InfoPlist.xcstrings ({len(INFO_PLIST_STRINGS)} keys) and Localizable.xcstrings ({len(TRANSLATIONS)} keys x {len(LOCALES)} locales).")


if __name__ == "__main__":
    main()
