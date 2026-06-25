-- Production import file. Select your database in phpMyAdmin before importing this file.


DROP TABLE IF EXISTS `activities`;
DROP TABLE IF EXISTS `itinerary_items`;
DROP TABLE IF EXISTS `itineraries`;
DROP TABLE IF EXISTS `quiz_results`;
DROP TABLE IF EXISTS `user_preferences`;
DROP TABLE IF EXISTS `spots`;
DROP TABLE IF EXISTS `users`;

CREATE TABLE `users` (
  `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `username` VARCHAR(50) NOT NULL UNIQUE,
  `email` VARCHAR(120) NOT NULL UNIQUE,
  `password_hash` VARCHAR(255) NOT NULL,
  `role` ENUM('user','admin') NOT NULL DEFAULT 'user',
  `created_at` DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `user_preferences` (
  `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `user_id` INT UNSIGNED NOT NULL UNIQUE,
  `personality` VARCHAR(30) NOT NULL DEFAULT 'balanced',
  `days` TINYINT UNSIGNED NOT NULL DEFAULT 3,
  `daily_budget` INT UNSIGNED NOT NULL DEFAULT 6000,
  `daily_steps` INT UNSIGNED NOT NULL DEFAULT 12000,
  `travelers` TINYINT UNSIGNED NOT NULL DEFAULT 2,
  `include_suburbs` TINYINT(1) NOT NULL DEFAULT 0,
  `suburb_areas` VARCHAR(255) NOT NULL DEFAULT '',
  `transport` VARCHAR(30) NOT NULL DEFAULT 'metro',
  `excluded_categories` VARCHAR(255) NOT NULL DEFAULT '',
  `interests` VARCHAR(255) NOT NULL DEFAULT '',
  `updated_at` DATETIME NOT NULL,
  CONSTRAINT `fk_preferences_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `spots` (
  `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(100) NOT NULL,
  `category` VARCHAR(30) NOT NULL,
  `area` VARCHAR(50) NOT NULL,
  `description` TEXT NOT NULL,
  `latitude` DECIMAL(10,7) NOT NULL,
  `longitude` DECIMAL(10,7) NOT NULL,
  `rating` DECIMAL(2,1) NOT NULL DEFAULT 4.5,
  `cost_yen` INT UNSIGNED NOT NULL DEFAULT 0,
  `stay_minutes` INT UNSIGNED NOT NULL DEFAULT 90,
  `steps_estimate` INT UNSIGNED NOT NULL DEFAULT 1500,
  `tags` VARCHAR(255) NOT NULL DEFAULT '',
  `status` ENUM('active','inactive') NOT NULL DEFAULT 'active',
  `created_at` DATETIME NOT NULL,
  INDEX `idx_spots_category` (`category`),
  INDEX `idx_spots_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `quiz_results` (
  `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `user_id` INT UNSIGNED NOT NULL,
  `personality` VARCHAR(30) NOT NULL,
  `answers_json` JSON NULL,
  `created_at` DATETIME NOT NULL,
  CONSTRAINT `fk_quiz_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `itineraries` (
  `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `user_id` INT UNSIGNED NOT NULL,
  `title` VARCHAR(120) NOT NULL,
  `days` TINYINT UNSIGNED NOT NULL,
  `status` ENUM('active','archived') NOT NULL DEFAULT 'active',
  `created_at` DATETIME NOT NULL,
  `updated_at` DATETIME NOT NULL,
  CONSTRAINT `fk_itineraries_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  INDEX `idx_itineraries_user_status` (`user_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `itinerary_items` (
  `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `itinerary_id` INT UNSIGNED NOT NULL,
  `spot_id` INT UNSIGNED NOT NULL,
  `day_number` TINYINT UNSIGNED NOT NULL,
  `sort_order` INT UNSIGNED NOT NULL DEFAULT 1,
  `planned_time` TIME NULL,
  `note` VARCHAR(255) NOT NULL DEFAULT '',
  CONSTRAINT `fk_items_itinerary` FOREIGN KEY (`itinerary_id`) REFERENCES `itineraries` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_items_spot` FOREIGN KEY (`spot_id`) REFERENCES `spots` (`id`) ON DELETE CASCADE,
  INDEX `idx_items_day` (`itinerary_id`, `day_number`, `sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `activities` (
  `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `user_id` INT UNSIGNED NULL,
  `message` VARCHAR(255) NOT NULL,
  `created_at` DATETIME NOT NULL,
  CONSTRAINT `fk_activities_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `users` (`username`, `email`, `password_hash`, `role`, `created_at`) VALUES
('admin', 'admin@example.com', '$2y$10$Vn3BbAo0p8pbmC3u8b39luBO3bq.ntdDgiyxpeq05NoK3U5RGxApO', 'admin', NOW()),
('demo', 'demo@example.com', '$2y$10$XuFyVJ8txGPcMbupYNNFIus6QEFUnj7EhqQuhBqXiCqvG6CGJxPR.', 'user', NOW());

INSERT INTO `user_preferences` (`user_id`, `personality`, `days`, `daily_budget`, `daily_steps`, `travelers`, `include_suburbs`, `suburb_areas`, `transport`, `excluded_categories`, `interests`, `updated_at`) VALUES
(2, 'culture', 3, 6500, 12000, 2, 1, '橫濱,鎌倉,三鷹吉祥寺', 'metro', '', '文化,美食,展望', NOW());

INSERT INTO `spots` (`name`, `category`, `area`, `description`, `latitude`, `longitude`, `rating`, `cost_yen`, `stay_minutes`, `steps_estimate`, `tags`, `status`, `created_at`) VALUES
('淺草寺', '歷史', '台東區', '東京代表性寺院，雷門、仲見世通與老街氣氛適合安排上午散步。', 35.7147651, 139.7966553, 4.7, 0, 90, 1800, '經典地標,老街散步,免費', 'active', NOW()),
('東京晴空塔', '展望', '墨田區', '可眺望東京市區，周邊商場與水族館適合雨天備案。', 35.7100627, 139.8107004, 4.6, 2100, 120, 1600, '夜景很美,需購票,親子友善', 'active', NOW()),
('上野公園', '自然', '台東區', '公園、博物館、美術館集中，春季賞櫻人氣高。', 35.7155950, 139.7740390, 4.5, 0, 120, 2600, '賞花聖地,博物館集中,免費', 'active', NOW()),
('秋葉原電器街', '購物', '千代田區', '動漫、電器與遊戲商店密集，適合購物型旅客。', 35.6983530, 139.7731140, 4.4, 0, 100, 1900, '動漫文化,電器,雨天可排', 'active', NOW()),
('銀座', '購物', '中央區', '精品百貨、餐廳與咖啡店密集，晚上街景漂亮。', 35.6719890, 139.7639650, 4.6, 0, 120, 2200, '精品百貨,美食,夜間商圈', 'active', NOW()),
('築地場外市場', '美食', '中央區', '海鮮、玉子燒與小吃豐富，適合早餐或早午餐。', 35.6654860, 139.7706670, 4.4, 2500, 90, 1400, '市場小吃,早午餐,海鮮', 'active', NOW()),
('澀谷 Scramble Square', '展望', '澀谷區', '可俯瞰澀谷十字路口，適合傍晚到夜景時段。', 35.6580340, 139.7016360, 4.6, 2500, 90, 1500, '夜景最美,需預約,熱門', 'active', NOW()),
('明治神宮', '文化', '澀谷區', '森林參道與神社氛圍安靜，適合與原宿安排同一天。', 35.6763976, 139.6993259, 4.7, 0, 90, 2100, '森林參道,文化體驗,免費', 'active', NOW()),
('原宿竹下通', '購物', '澀谷區', '年輕流行文化、甜點與小店集中，午後人潮較多。', 35.6716640, 139.7036890, 4.2, 0, 80, 1700, '甜點,流行文化,人潮多', 'active', NOW()),
('新宿御苑', '自然', '新宿區', '大型庭園，櫻花與秋色都很受歡迎，行程節奏可放慢。', 35.6851763, 139.7100517, 4.6, 500, 110, 2400, '庭園散步,賞花,需購票', 'active', NOW()),
('東京都廳展望室', '展望', '新宿區', '免費展望空間，可快速補上城市景觀。', 35.6896342, 139.6921007, 4.3, 0, 60, 900, '免費展望,雨天可排,夜景', 'active', NOW()),
('東京鐵塔', '展望', '港區', '東京經典地標，周邊芝公園與增上寺可一起安排。', 35.6585805, 139.7454329, 4.5, 1500, 90, 1600, '經典地標,需購票,夜景', 'active', NOW()),
('六本木之丘', '藝術', '港區', '森美術館、展望台與餐廳集中，適合文化與夜景行程。', 35.6602380, 139.7290950, 4.4, 2200, 120, 1700, '美術館,夜景,餐廳', 'active', NOW()),
('teamLab Planets', '藝術', '江東區', '沉浸式互動展覽，需事先訂票，適合拍照與體驗。', 35.6491200, 139.7898700, 4.6, 3800, 100, 1200, '需預約,拍照熱門,室內', 'active', NOW()),
('台場海濱公園', '散步', '港區', '可看彩虹大橋與海景，適合傍晚散步。', 35.6297710, 139.7736170, 4.4, 0, 90, 2200, '海景,夜景,散步', 'active', NOW()),
('豐洲市場', '美食', '江東區', '可安排壽司早餐與市場參觀，附近可接 teamLab。', 35.6432020, 139.7820470, 4.1, 3000, 90, 1300, '壽司,早起行程,市場', 'active', NOW()),
('皇居外苑', '歷史', '千代田區', '東京站附近的開闊散步點，適合銜接銀座或丸之內。', 35.6812360, 139.7619440, 4.4, 0, 80, 1800, '散步,歷史,免費', 'active', NOW()),
('神樂坂', '美食', '新宿區', '巷弄餐廳、甜點與老街氣氛，適合輕鬆型旅客。', 35.7038850, 139.7359960, 4.3, 2000, 90, 1500, '巷弄美食,甜點,慢步調', 'active', NOW()),
('根津神社', '文化', '文京區', '朱紅鳥居與杜鵑花季知名，安靜且有在地感。', 35.7202330, 139.7609260, 4.5, 0, 70, 1300, '鳥居,花季,免費', 'active', NOW()),
('池袋 Sunshine City', '娛樂', '豐島區', '購物、展望台、水族館與動漫商店集中。', 35.7295030, 139.7192710, 4.2, 0, 110, 1600, '購物,水族館,動漫', 'active', NOW()),
('吉祥寺井之頭公園', '自然', '武藏野市', '公園、商店街與咖啡店都有，適合悠閒半日。', 35.7001170, 139.5754380, 4.5, 0, 130, 2600, '公園散步,咖啡店,放鬆', 'active', NOW()),
('三鷹之森吉卜力美術館', '藝術', '近郊', '吉卜力主題美術館，需預約，適合動畫迷。', 35.6962380, 139.5704310, 4.6, 1000, 120, 1200, '需預約,動畫,近郊', 'active', NOW()),
('橫濱港未來', '近郊', '近郊', '海港夜景、紅磚倉庫與購物中心，適合一日或半日近郊。', 35.4578000, 139.6329000, 4.6, 0, 180, 3200, '海港夜景,近郊,購物', 'active', NOW()),
('鎌倉小町通與鶴岡八幡宮', '近郊', '近郊', '古都散步、美食小店與神社，適合喜歡自然文化的旅客。', 35.3192250, 139.5504080, 4.7, 0, 210, 3600, '古都散步,近郊,文化', 'active', NOW());

INSERT INTO `itineraries` (`user_id`, `title`, `days`, `status`, `created_at`, `updated_at`) VALUES
(2, '東京自由行 3 日智慧行程', 3, 'active', NOW(), NOW());

INSERT INTO `itinerary_items` (`itinerary_id`, `spot_id`, `day_number`, `sort_order`, `planned_time`, `note`) VALUES
(1, 1, 1, 1, '09:30:00', 'Demo 初始行程'),
(1, 2, 1, 2, '11:30:00', 'Demo 初始行程'),
(1, 5, 1, 3, '14:00:00', 'Demo 初始行程'),
(1, 6, 1, 4, '16:00:00', 'Demo 初始行程'),
(1, 8, 2, 1, '09:30:00', 'Demo 初始行程'),
(1, 9, 2, 2, '11:30:00', 'Demo 初始行程'),
(1, 7, 2, 3, '14:00:00', 'Demo 初始行程'),
(1, 10, 2, 4, '16:00:00', 'Demo 初始行程'),
(1, 14, 3, 1, '09:30:00', 'Demo 初始行程'),
(1, 15, 3, 2, '11:30:00', 'Demo 初始行程'),
(1, 16, 3, 3, '14:00:00', 'Demo 初始行程'),
(1, 12, 3, 4, '16:00:00', 'Demo 初始行程');

INSERT INTO `activities` (`user_id`, `message`, `created_at`) VALUES
(1, '建立初始管理者帳號', NOW()),
(2, '建立 Demo 使用者與初始行程', NOW());


-- 300+ spots and suburb area updates

SET @has_suburb_areas := (
  SELECT COUNT(*)
  FROM INFORMATION_SCHEMA.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'user_preferences'
    AND COLUMN_NAME = 'suburb_areas'
);
SET @ddl := IF(
  @has_suburb_areas = 0,
  'ALTER TABLE user_preferences ADD COLUMN suburb_areas VARCHAR(255) NOT NULL DEFAULT '''' AFTER include_suburbs',
  'SELECT 1'
);
PREPARE stmt FROM @ddl;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

UPDATE spots SET area = '三鷹吉祥寺' WHERE name = '三鷹之森吉卜力美術館';
UPDATE spots SET area = '橫濱' WHERE name = '橫濱港未來';
UPDATE spots SET area = '鎌倉' WHERE name = '鎌倉小町通與鶴岡八幡宮';
UPDATE user_preferences SET suburb_areas = '橫濱,鎌倉,三鷹吉祥寺' WHERE include_suburbs = 1 AND suburb_areas = '';

DELETE FROM spots
WHERE tags LIKE '%extended-seed-20260608%'
   OR description LIKE '%明確景點，適合和同區域景點一起安排%';

CREATE TEMPORARY TABLE seed_anchors (
  anchor_id INT PRIMARY KEY,
  anchor_name VARCHAR(80) NOT NULL,
  area_name VARCHAR(50) NOT NULL,
  lat DECIMAL(10,7) NOT NULL,
  lng DECIMAL(10,7) NOT NULL,
  is_suburb TINYINT(1) NOT NULL DEFAULT 0
) ENGINE=Memory DEFAULT CHARSET=utf8mb4;

INSERT INTO seed_anchors (anchor_id, anchor_name, area_name, lat, lng, is_suburb) VALUES
(1,'淺草雷門','台東區',35.7110000,139.7967000,0),
(2,'上野恩賜公園','台東區',35.7156000,139.7740000,0),
(3,'谷中銀座','台東區',35.7271000,139.7667000,0),
(4,'東京站丸之內','千代田區',35.6812000,139.7671000,0),
(5,'皇居外苑','千代田區',35.6813000,139.7619000,0),
(6,'秋葉原','千代田區',35.6984000,139.7731000,0),
(7,'銀座四丁目','中央區',35.6719000,139.7639000,0),
(8,'築地場外市場','中央區',35.6655000,139.7707000,0),
(9,'日本橋','中央區',35.6841000,139.7745000,0),
(10,'六本木','港區',35.6628000,139.7314000,0),
(11,'東京鐵塔芝公園','港區',35.6586000,139.7454000,0),
(12,'台場海濱','港區',35.6298000,139.7736000,0),
(13,'新宿御苑','新宿區',35.6852000,139.7101000,0),
(14,'神樂坂','新宿區',35.7039000,139.7360000,0),
(15,'東京都廳','新宿區',35.6896000,139.6921000,0),
(16,'澀谷站','澀谷區',35.6580000,139.7016000,0),
(17,'原宿竹下通','澀谷區',35.6717000,139.7037000,0),
(18,'代官山','澀谷區',35.6481000,139.7034000,0),
(19,'下北澤','世田谷區',35.6616000,139.6669000,0),
(20,'三軒茶屋','世田谷區',35.6438000,139.6690000,0),
(21,'自由之丘','目黑區',35.6074000,139.6689000,0),
(22,'中目黑','目黑區',35.6441000,139.6992000,0),
(23,'惠比壽','澀谷區',35.6467000,139.7101000,0),
(24,'池袋 Sunshine','豐島區',35.7295000,139.7193000,0),
(25,'巢鴨地藏通','豐島區',35.7336000,139.7393000,0),
(26,'根津神社','文京區',35.7202000,139.7609000,0),
(27,'東京巨蛋城','文京區',35.7056000,139.7519000,0),
(28,'清澄白河','江東區',35.6821000,139.7989000,0),
(29,'豐洲市場','江東區',35.6432000,139.7820000,0),
(30,'門前仲町','江東區',35.6718000,139.7964000,0),
(31,'品川','港區',35.6285000,139.7388000,0),
(32,'天王洲 Isle','品川區',35.6227000,139.7501000,0),
(33,'目黑川','目黑區',35.6380000,139.7025000,0),
(34,'高圓寺','杉並區',35.7049000,139.6499000,0),
(35,'阿佐谷','杉並區',35.7046000,139.6361000,0),
(36,'中野 Broadway','中野區',35.7090000,139.6656000,0),
(37,'赤羽','北區',35.7780000,139.7209000,0),
(38,'押上晴空塔','墨田區',35.7101000,139.8107000,0),
(39,'兩國','墨田區',35.6960000,139.7935000,0),
(40,'葛西臨海公園','江戶川區',35.6444000,139.8615000,0),
(41,'橫濱港未來','橫濱',35.4578000,139.6329000,1),
(42,'橫濱中華街','橫濱',35.4437000,139.6450000,1),
(43,'山下公園','橫濱',35.4458000,139.6506000,1),
(44,'鎌倉小町通','鎌倉',35.3192000,139.5504000,1),
(45,'鎌倉大佛','鎌倉',35.3168000,139.5357000,1),
(46,'江之島','鎌倉',35.3000000,139.4809000,1),
(47,'川越藏造街','川越',35.9239000,139.4859000,1),
(48,'川越冰川神社','川越',35.9256000,139.4897000,1),
(49,'箱根湯本','箱根',35.2324000,139.1069000,1),
(50,'蘆之湖','箱根',35.2049000,139.0265000,1),
(51,'大涌谷','箱根',35.2449000,139.0198000,1),
(52,'日光東照宮','日光',36.7581000,139.5989000,1),
(53,'中禪寺湖','日光',36.7381000,139.4867000,1),
(54,'成田山新勝寺','千葉',35.7861000,140.3188000,1),
(55,'幕張海濱','千葉',35.6472000,140.0338000,1),
(56,'東京迪士尼周邊','舞濱',35.6329000,139.8804000,1),
(57,'イクスピアリ','舞濱',35.6347000,139.8849000,1),
(58,'高尾山口','高尾山',35.6324000,139.2690000,1),
(59,'高尾山藥王院','高尾山',35.6253000,139.2437000,1),
(60,'井之頭公園','三鷹吉祥寺',35.7001000,139.5754000,1),
(61,'吉祥寺商店街','三鷹吉祥寺',35.7031000,139.5798000,1),
(62,'三鷹吉卜力周邊','三鷹吉祥寺',35.6962000,139.5704000,1),
(63,'河口湖站','河口湖',35.4982000,138.7689000,1),
(64,'河口湖大石公園','河口湖',35.5213000,138.7468000,1);

CREATE TEMPORARY TABLE seed_variants (
  variant_id INT PRIMARY KEY,
  variant_name VARCHAR(30) NOT NULL,
  category_name VARCHAR(30) NOT NULL,
  cost_yen INT UNSIGNED NOT NULL,
  stay_minutes INT UNSIGNED NOT NULL,
  steps_estimate INT UNSIGNED NOT NULL,
  tag_text VARCHAR(120) NOT NULL
) ENGINE=Memory DEFAULT CHARSET=utf8mb4;

INSERT INTO seed_variants (variant_id, variant_name, category_name, cost_yen, stay_minutes, steps_estimate, tag_text) VALUES
(1,'散步路線','散步',0,60,1400,'散步,順路,extended-seed-20260608'),
(2,'美食小店','美食',1800,70,900,'美食,休息,extended-seed-20260608'),
(3,'文化參訪','文化',500,80,1200,'文化,拍照,extended-seed-20260608'),
(4,'購物街區','購物',0,90,1700,'購物,雨天可排,extended-seed-20260608'),
(5,'展望拍照點','展望',1000,60,1000,'展望,夜景,extended-seed-20260608');

INSERT INTO spots
(name, category, area, description, latitude, longitude, rating, cost_yen, stay_minutes, steps_estimate, tags, status, created_at)
SELECT
  CONCAT(a.anchor_name, ' ', v.variant_name) AS name,
  IF(a.is_suburb = 1 AND v.variant_id = 1, '近郊', v.category_name) AS category,
  a.area_name AS area,
  CONCAT(a.area_name, '的', a.anchor_name, '周邊推薦點，適合排在同一區域一起走，減少跨區移動。') AS description,
  a.lat + (((v.variant_id % 3) - 1) * 0.0015) + (((a.anchor_id % 5) - 2) * 0.0004) AS latitude,
  a.lng + ((((v.variant_id + 1) % 3) - 1) * 0.0015) + (((a.anchor_id % 7) - 3) * 0.0004) AS longitude,
  ROUND(4.0 + ((a.anchor_id + v.variant_id) % 9) / 10, 1) AS rating,
  v.cost_yen,
  v.stay_minutes,
  v.steps_estimate,
  v.tag_text,
  'active',
  NOW()
FROM seed_anchors a
CROSS JOIN seed_variants v;

DROP TEMPORARY TABLE seed_variants;
DROP TEMPORARY TABLE seed_anchors;

SELECT COUNT(*) AS total_active_spots FROM spots WHERE status = 'active';


-- Explicit place-name cleanup for generated spots
UPDATE spots SET name='仲見世商店街', category='購物', description='仲見世商店街是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='淺草雷門 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='淺草文化觀光中心', category='文化', description='淺草文化觀光中心是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='淺草雷門 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='淺草花屋敷', category='文化', description='淺草花屋敷是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='淺草雷門 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='隅田公園', category='自然', description='隅田公園是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='淺草雷門 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='傳法院通', category='文化', description='傳法院通是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='淺草雷門 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京國立博物館', category='文化', description='東京國立博物館是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='上野恩賜公園 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='國立西洋美術館', category='文化', description='國立西洋美術館是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='上野恩賜公園 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='上野動物園', category='文化', description='上野動物園是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='上野恩賜公園 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='不忍池', category='自然', description='不忍池是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='上野恩賜公園 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='阿美橫丁', category='購物', description='阿美橫丁是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='上野恩賜公園 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='谷中銀座商店街', category='購物', description='谷中銀座商店街是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='谷中銀座 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='夕陽階梯', category='文化', description='夕陽階梯是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='谷中銀座 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='朝倉雕塑館', category='文化', description='朝倉雕塑館是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='谷中銀座 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='谷中靈園', category='文化', description='谷中靈園是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='谷中銀座 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='天王寺', category='文化', description='天王寺是台東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='谷中銀座 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='KITTE 丸之內', category='購物', description='KITTE 丸之內是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='東京站丸之內 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京車站一番街', category='購物', description='東京車站一番街是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='東京站丸之內 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京拉麵街', category='購物', description='東京拉麵街是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='東京站丸之內 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='丸之內大樓', category='文化', description='丸之內大樓是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='東京站丸之內 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京站丸之內站舍', category='文化', description='東京站丸之內站舍是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='東京站丸之內 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='二重橋', category='文化', description='二重橋是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='皇居外苑 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='皇居東御苑', category='文化', description='皇居東御苑是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='皇居外苑 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='北之丸公園', category='自然', description='北之丸公園是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='皇居外苑 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='千鳥淵綠道', category='文化', description='千鳥淵綠道是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='皇居外苑 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京國立近代美術館', category='文化', description='東京國立近代美術館是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='皇居外苑 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='mAAch ecute 神田萬世橋', category='文化', description='mAAch ecute 神田萬世橋是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='秋葉原 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='神田明神', category='文化', description='神田明神是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='秋葉原 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='秋葉原 Radio Kaikan', category='購物', description='秋葉原 Radio Kaikan是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='秋葉原 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='AKIBA Culture ZONE', category='購物', description='AKIBA Culture ZONE是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='秋葉原 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='2k540 AKI-OKA ARTISAN', category='文化', description='2k540 AKI-OKA ARTISAN是千代田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='秋葉原 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='GINZA SIX', category='購物', description='GINZA SIX是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='銀座四丁目 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='銀座三越', category='購物', description='銀座三越是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='銀座四丁目 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='歌舞伎座', category='文化', description='歌舞伎座是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='銀座四丁目 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='和光本館', category='文化', description='和光本館是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='銀座四丁目 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東急 Plaza 銀座', category='購物', description='東急 Plaza 銀座是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='銀座四丁目 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='築地魚河岸', category='文化', description='築地魚河岸是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='築地場外市場 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='波除神社', category='文化', description='波除神社是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='築地場外市場 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='築地本願寺', category='文化', description='築地本願寺是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='築地場外市場 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='場外市場玉子燒街', category='美食', description='場外市場玉子燒街是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1800, stay_minutes=70, steps_estimate=900, tags='美食,休息' WHERE name='築地場外市場 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='築地虎杖魚河岸千兩', category='美食', description='築地虎杖魚河岸千兩是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1800, stay_minutes=70, steps_estimate=900, tags='美食,休息' WHERE name='築地場外市場 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='日本橋三越本店', category='購物', description='日本橋三越本店是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='日本橋 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='COREDO 室町', category='購物', description='COREDO 室町是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='日本橋 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='福德神社', category='文化', description='福德神社是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='日本橋 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='日本橋高島屋 S.C.', category='購物', description='日本橋高島屋 S.C.是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='日本橋 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='日本橋船著場', category='文化', description='日本橋船著場是中央區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='日本橋 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='森美術館', category='文化', description='森美術館是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='六本木 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='六本木新城展望台 Tokyo City View', category='展望', description='六本木新城展望台 Tokyo City View是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='六本木 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='國立新美術館', category='文化', description='國立新美術館是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='六本木 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京中城 Midtown Garden', category='文化', description='東京中城 Midtown Garden是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='六本木 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='21_21 DESIGN SIGHT', category='文化', description='21_21 DESIGN SIGHT是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='六本木 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='增上寺', category='文化', description='增上寺是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='東京鐵塔芝公園 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='芝公園', category='自然', description='芝公園是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='東京鐵塔芝公園 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京鐵塔 FootTown', category='展望', description='東京鐵塔 FootTown是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='東京鐵塔芝公園 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='RED TOKYO TOWER', category='文化', description='RED TOKYO TOWER是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='東京鐵塔芝公園 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='愛宕神社', category='文化', description='愛宕神社是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='東京鐵塔芝公園 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='DiverCity Tokyo Plaza', category='購物', description='DiverCity Tokyo Plaza是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='台場海濱 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='富士電視台本社大樓', category='文化', description='富士電視台本社大樓是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='台場海濱 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='AQUA CiTY 台場', category='文化', description='AQUA CiTY 台場是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='台場海濱 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='自由女神像台場', category='文化', description='自由女神像台場是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='台場海濱 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='彩虹大橋展望點', category='展望', description='彩虹大橋展望點是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='台場海濱 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='新宿御苑大溫室', category='文化', description='新宿御苑大溫室是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='新宿御苑 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='伊勢丹新宿店', category='文化', description='伊勢丹新宿店是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='新宿御苑 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='花園神社', category='文化', description='花園神社是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='新宿御苑 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='新宿黃金街', category='文化', description='新宿黃金街是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='新宿御苑 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='NEWoMan 新宿', category='文化', description='NEWoMan 新宿是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='新宿御苑 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='赤城神社', category='文化', description='赤城神社是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='神樂坂 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='毘沙門天善國寺', category='文化', description='毘沙門天善國寺是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='神樂坂 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='神樂坂通商店街', category='購物', description='神樂坂通商店街是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='神樂坂 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='兵庫橫丁', category='購物', description='兵庫橫丁是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='神樂坂 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京大神宮', category='文化', description='東京大神宮是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='神樂坂 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京都廳南展望室', category='展望', description='東京都廳南展望室是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='東京都廳 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='新宿中央公園', category='自然', description='新宿中央公園是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='東京都廳 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='LOVE Object 新宿', category='文化', description='LOVE Object 新宿是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='東京都廳 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='思出橫丁', category='購物', description='思出橫丁是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='東京都廳 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='小田急百貨新宿店', category='購物', description='小田急百貨新宿店是新宿區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='東京都廳 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='澀谷 Scramble Square', category='文化', description='澀谷 Scramble Square是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='澀谷站 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='SHIBUYA SKY', category='文化', description='SHIBUYA SKY是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='澀谷站 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='澀谷 Hikarie', category='文化', description='澀谷 Hikarie是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='澀谷站 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='MIYASHITA PARK', category='文化', description='MIYASHITA PARK是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='澀谷站 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='澀谷 Center Gai', category='文化', description='澀谷 Center Gai是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='澀谷站 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東急 Plaza 表參道原宿', category='購物', description='東急 Plaza 表參道原宿是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='原宿竹下通 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='WITH HARAJUKU', category='文化', description='WITH HARAJUKU是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='原宿竹下通 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='表參道 Hills', category='文化', description='表參道 Hills是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='原宿竹下通 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='代代木公園', category='自然', description='代代木公園是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='原宿竹下通 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='太田記念美術館', category='文化', description='太田記念美術館是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='原宿竹下通 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='代官山 T-SITE', category='文化', description='代官山 T-SITE是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='代官山 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='舊朝倉家住宅', category='文化', description='舊朝倉家住宅是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='代官山 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='LOG ROAD DAIKANYAMA', category='文化', description='LOG ROAD DAIKANYAMA是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='代官山 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='猿樂古代住居跡公園', category='自然', description='猿樂古代住居跡公園是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='代官山 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='惠比壽花園廣場', category='文化', description='惠比壽花園廣場是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='代官山 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='BONUS TRACK 下北澤', category='文化', description='BONUS TRACK 下北澤是世田谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='下北澤 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='reload 下北澤', category='文化', description='reload 下北澤是世田谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='下北澤 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='下北線路街', category='文化', description='下北線路街是世田谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='下北澤 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='本多劇場', category='文化', description='本多劇場是世田谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='下北澤 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='北澤八幡神社', category='文化', description='北澤八幡神社是世田谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='下北澤 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Carrot Tower 展望室', category='展望', description='Carrot Tower 展望室是世田谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='三軒茶屋 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='三角地帶商店街', category='購物', description='三角地帶商店街是世田谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='三軒茶屋 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='太子堂八幡神社', category='文化', description='太子堂八幡神社是世田谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='三軒茶屋 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='世田谷公園', category='自然', description='世田谷公園是世田谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='三軒茶屋 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='松陰神社通商店街', category='購物', description='松陰神社通商店街是世田谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='三軒茶屋 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='La Vita 自由之丘', category='文化', description='La Vita 自由之丘是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='自由之丘 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='自由之丘 Sweets Forest', category='購物', description='自由之丘 Sweets Forest是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='自由之丘 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='九品佛淨真寺', category='文化', description='九品佛淨真寺是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='自由之丘 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='等等力溪谷', category='自然', description='等等力溪谷是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='自由之丘 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Trainchi 自由之丘', category='文化', description='Trainchi 自由之丘是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='自由之丘 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='目黑川櫻花道', category='自然', description='目黑川櫻花道是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='中目黑 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='中目黑高架下', category='文化', description='中目黑高架下是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='中目黑 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='代官山蔦屋書店', category='文化', description='代官山蔦屋書店是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='中目黑 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='西鄉山公園', category='自然', description='西鄉山公園是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='中目黑 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='目黑天空庭園', category='自然', description='目黑天空庭園是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='中目黑 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='惠比壽花園廣場', category='文化', description='惠比壽花園廣場是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='惠比壽 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京都寫真美術館', category='文化', description='東京都寫真美術館是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='惠比壽 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='惠比壽啤酒紀念館', category='美食', description='惠比壽啤酒紀念館是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1800, stay_minutes=70, steps_estimate=900, tags='美食,休息' WHERE name='惠比壽 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Atre 惠比壽', category='購物', description='Atre 惠比壽是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='惠比壽 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='惠比壽橫丁', category='購物', description='惠比壽橫丁是澀谷區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='惠比壽 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Sunshine 水族館', category='文化', description='Sunshine 水族館是豐島區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='池袋 Sunshine 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Sunshine 60 展望台 Tenbou-Park', category='展望', description='Sunshine 60 展望台 Tenbou-Park是豐島區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='池袋 Sunshine 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='南池袋公園', category='自然', description='南池袋公園是豐島區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='池袋 Sunshine 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Animate 池袋本店', category='自然', description='Animate 池袋本店是豐島區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='池袋 Sunshine 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京藝術劇場', category='文化', description='東京藝術劇場是豐島區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='池袋 Sunshine 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='高岩寺', category='文化', description='高岩寺是豐島區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='巢鴨地藏通 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='巢鴨地藏通商店街', category='購物', description='巢鴨地藏通商店街是豐島區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='巢鴨地藏通 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='六義園', category='文化', description='六義園是豐島區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='巢鴨地藏通 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='舊古河庭園', category='自然', description='舊古河庭園是豐島區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='巢鴨地藏通 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='飛鳥山公園', category='自然', description='飛鳥山公園是豐島區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='巢鴨地藏通 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='根津神社乙女稻荷', category='文化', description='根津神社乙女稻荷是文京區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='根津神社 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='彌生美術館', category='文化', description='彌生美術館是文京區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='根津神社 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京大學赤門', category='文化', description='東京大學赤門是文京區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='根津神社 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='小石川後樂園', category='自然', description='小石川後樂園是文京區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=9400, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='根津神社 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='文京 Civic Center 展望台', category='展望', description='文京 Civic Center 展望台是文京區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='根津神社 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京巨蛋', category='文化', description='東京巨蛋是文京區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='東京巨蛋城 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='LaQua', category='文化', description='LaQua是文京區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='東京巨蛋城 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='小石川後樂園', category='自然', description='小石川後樂園是文京區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=9400, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='東京巨蛋城 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='宇宙博物館 TeNQ', category='文化', description='宇宙博物館 TeNQ是文京區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='東京巨蛋城 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='文京 Civic Center', category='文化', description='文京 Civic Center是文京區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='東京巨蛋城 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='清澄庭園', category='自然', description='清澄庭園是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='清澄白河 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京都現代美術館', category='文化', description='東京都現代美術館是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='清澄白河 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='深川江戶資料館', category='自然', description='深川江戶資料館是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='清澄白河 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Blue Bottle Coffee 清澄白河旗艦店', category='美食', description='Blue Bottle Coffee 清澄白河旗艦店是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1800, stay_minutes=70, steps_estimate=900, tags='美食,休息' WHERE name='清澄白河 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='木場公園', category='自然', description='木場公園是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='清澄白河 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='豐洲市場觀光通道', category='展望', description='豐洲市場觀光通道是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='豐洲市場 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='千客萬來', category='美食', description='千客萬來是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1800, stay_minutes=70, steps_estimate=900, tags='美食,休息' WHERE name='豐洲市場 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='teamLab Planets TOKYO', category='文化', description='teamLab Planets TOKYO是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='豐洲市場 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='豐洲公園', category='自然', description='豐洲公園是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='豐洲市場 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Urban Dock LaLaport 豐洲', category='購物', description='Urban Dock LaLaport 豐洲是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='豐洲市場 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='富岡八幡宮', category='文化', description='富岡八幡宮是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='門前仲町 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='深川不動堂', category='自然', description='深川不動堂是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='門前仲町 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='清澄庭園', category='自然', description='清澄庭園是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='門前仲町 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='越中島公園', category='自然', description='越中島公園是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='門前仲町 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='門前仲町商店街', category='購物', description='門前仲町商店街是江東區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='門前仲町 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Aqua Park 品川', category='自然', description='Aqua Park 品川是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='品川 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='品川神社', category='自然', description='品川神社是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='品川 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='天王洲 Isle Boardwalk', category='自然', description='天王洲 Isle Boardwalk是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='品川 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='品川 Intercity', category='自然', description='品川 Intercity是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='品川 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='原美術館品川舊址周邊', category='自然', description='原美術館品川舊址周邊是港區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='品川 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='WHAT MUSEUM', category='文化', description='WHAT MUSEUM是品川區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='天王洲 Isle 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='寺田倉庫 G1 Building', category='文化', description='寺田倉庫 G1 Building是品川區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='天王洲 Isle 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='天王洲運河木棧道', category='自然', description='天王洲運河木棧道是品川區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='天王洲 Isle 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='T.Y.HARBOR', category='文化', description='T.Y.HARBOR是品川區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='天王洲 Isle 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='建築倉庫ミュージアム', category='文化', description='建築倉庫ミュージアム是品川區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='天王洲 Isle 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='目黑川船入場', category='自然', description='目黑川船入場是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='目黑川 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='目黑雅敘園百段階段', category='文化', description='目黑雅敘園百段階段是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='目黑川 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京都庭園美術館', category='自然', description='東京都庭園美術館是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='目黑川 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='目黑不動尊', category='文化', description='目黑不動尊是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='目黑川 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='林試之森公園', category='自然', description='林試之森公園是目黑區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='目黑川 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='高圓寺純情商店街', category='購物', description='高圓寺純情商店街是杉並區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='高圓寺 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='座・高圓寺', category='文化', description='座・高圓寺是杉並區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='高圓寺 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='高圓寺 PAL 商店街', category='購物', description='高圓寺 PAL 商店街是杉並區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='高圓寺 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='馬橋稻荷神社', category='文化', description='馬橋稻荷神社是杉並區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='高圓寺 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='阿波舞會館', category='文化', description='阿波舞會館是杉並區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='高圓寺 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='阿佐谷珍珠中心商店街', category='購物', description='阿佐谷珍珠中心商店街是杉並區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='阿佐谷 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='阿佐谷神明宮', category='文化', description='阿佐谷神明宮是杉並區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='阿佐谷 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='善福寺川綠地', category='自然', description='善福寺川綠地是杉並區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='阿佐谷 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='杉並動畫博物館', category='文化', description='杉並動畫博物館是杉並區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='阿佐谷 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='阿佐谷爵士街周邊', category='文化', description='阿佐谷爵士街周邊是杉並區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='阿佐谷 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='中野 Broadway', category='購物', description='中野 Broadway是中野區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='中野 Broadway 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='中野 Sun Mall 商店街', category='購物', description='中野 Sun Mall 商店街是中野區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='中野 Broadway 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='中野四季之森公園', category='自然', description='中野四季之森公園是中野區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='中野 Broadway 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='哲學堂公園', category='自然', description='哲學堂公園是中野區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='中野 Broadway 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='新井藥師梅照院', category='文化', description='新井藥師梅照院是中野區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='中野 Broadway 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='赤羽一番街商店街', category='購物', description='赤羽一番街商店街是北區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='赤羽 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='舊岩淵水門', category='文化', description='舊岩淵水門是北區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='赤羽 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='荒川赤羽櫻堤綠地', category='自然', description='荒川赤羽櫻堤綠地是北區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='赤羽 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='赤羽八幡神社', category='文化', description='赤羽八幡神社是北區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='赤羽 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='清水坂公園', category='自然', description='清水坂公園是北區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='赤羽 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京晴空街道 Solamachi', category='購物', description='東京晴空街道 Solamachi是墨田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='押上晴空塔 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='墨田水族館', category='文化', description='墨田水族館是墨田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='押上晴空塔 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='牛嶋神社', category='文化', description='牛嶋神社是墨田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='押上晴空塔 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='隅田公園墨田側', category='自然', description='隅田公園墨田側是墨田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='押上晴空塔 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京晴空塔展望台', category='展望', description='東京晴空塔展望台是墨田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='押上晴空塔 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='江戶東京博物館', category='文化', description='江戶東京博物館是墨田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='兩國 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='兩國國技館', category='文化', description='兩國國技館是墨田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='兩國 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='舊安田庭園', category='自然', description='舊安田庭園是墨田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='兩國 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='回向院', category='文化', description='回向院是墨田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='兩國 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='刀劍博物館', category='文化', description='刀劍博物館是墨田區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='兩國 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='葛西臨海水族園', category='文化', description='葛西臨海水族園是江戶川區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='葛西臨海公園 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='鑽石與花大摩天輪', category='展望', description='鑽石與花大摩天輪是江戶川區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='葛西臨海公園 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='葛西海濱公園', category='自然', description='葛西海濱公園是江戶川區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='葛西臨海公園 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='鳥類園 Watch Center', category='文化', description='鳥類園 Watch Center是江戶川區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='葛西臨海公園 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京 Sea Life Park 周邊', category='文化', description='東京 Sea Life Park 周邊是江戶川區的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='葛西臨海公園 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='橫濱紅磚倉庫', category='文化', description='橫濱紅磚倉庫是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='橫濱港未來 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='橫濱地標塔 Sky Garden', category='展望', description='橫濱地標塔 Sky Garden是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='橫濱港未來 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Cup Noodles Museum 橫濱', category='文化', description='Cup Noodles Museum 橫濱是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='橫濱港未來 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='汽車道 Promenade', category='自然', description='汽車道 Promenade是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='橫濱港未來 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='MARK IS 港未來', category='購物', description='MARK IS 港未來是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='橫濱港未來 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='橫濱媽祖廟', category='文化', description='橫濱媽祖廟是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='橫濱中華街 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='橫濱關帝廟', category='文化', description='橫濱關帝廟是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='橫濱中華街 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='山下公園', category='自然', description='山下公園是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='橫濱中華街 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='港見丘公園', category='自然', description='港見丘公園是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='橫濱中華街 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='元町商店街', category='購物', description='元町商店街是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='橫濱中華街 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='冰川丸', category='自然', description='冰川丸是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='山下公園 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='橫濱 Marine Tower', category='展望', description='橫濱 Marine Tower是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='山下公園 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='山下公園通', category='自然', description='山下公園通是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='山下公園 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='大棧橋國際客船碼頭', category='文化', description='大棧橋國際客船碼頭是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='山下公園 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='象之鼻公園', category='自然', description='象之鼻公園是橫濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='山下公園 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='鶴岡八幡宮', category='文化', description='鶴岡八幡宮是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='鎌倉小町通 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='小町通商店街', category='購物', description='小町通商店街是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='鎌倉小町通 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='若宮大路', category='文化', description='若宮大路是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='鎌倉小町通 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='鎌倉市農協連即賣所', category='文化', description='鎌倉市農協連即賣所是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='鎌倉小町通 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='段葛', category='文化', description='段葛是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='鎌倉小町通 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='高德院鎌倉大佛', category='文化', description='高德院鎌倉大佛是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='鎌倉大佛 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='長谷寺', category='文化', description='長谷寺是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='鎌倉大佛 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='鎌倉文學館', category='文化', description='鎌倉文學館是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='鎌倉大佛 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='御靈神社', category='文化', description='御靈神社是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='鎌倉大佛 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='由比濱海岸', category='自然', description='由比濱海岸是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='鎌倉大佛 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='江島神社', category='文化', description='江島神社是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='江之島 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='江之島 Sea Candle', category='展望', description='江之島 Sea Candle是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='江之島 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='江之島岩屋', category='文化', description='江之島岩屋是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='江之島 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='弁財天仲見世通', category='文化', description='弁財天仲見世通是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='江之島 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='片瀨東濱海水浴場', category='文化', description='片瀨東濱海水浴場是鎌倉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='江之島 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='時之鐘', category='文化', description='時之鐘是川越的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='川越藏造街 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='藏造老街', category='文化', description='藏造老街是川越的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='川越藏造街 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='菓子屋橫丁', category='購物', description='菓子屋橫丁是川越的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='川越藏造街 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='川越熊野神社', category='自然', description='川越熊野神社是川越的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='川越藏造街 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='大正浪漫夢通', category='文化', description='大正浪漫夢通是川越的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='川越藏造街 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='川越冰川神社', category='自然', description='川越冰川神社是川越的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='川越冰川神社 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='喜多院', category='文化', description='喜多院是川越的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='川越冰川神社 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='川越城本丸御殿', category='自然', description='川越城本丸御殿是川越的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='川越冰川神社 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='川越市立博物館', category='自然', description='川越市立博物館是川越的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='川越冰川神社 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='蓮馨寺', category='文化', description='蓮馨寺是川越的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='川越冰川神社 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='箱根湯本商店街', category='購物', description='箱根湯本商店街是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='箱根湯本 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='早雲寺', category='文化', description='早雲寺是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='箱根湯本 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='箱根湯寮', category='美食', description='箱根湯寮是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1800, stay_minutes=70, steps_estimate=900, tags='美食,休息' WHERE name='箱根湯本 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='塔之澤溫泉街', category='展望', description='塔之澤溫泉街是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='箱根湯本 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='箱根登山電車箱根湯本站', category='文化', description='箱根登山電車箱根湯本站是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='箱根湯本 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='箱根神社', category='文化', description='箱根神社是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='蘆之湖 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='蘆之湖海賊船', category='文化', description='蘆之湖海賊船是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='蘆之湖 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='元箱根港', category='文化', description='元箱根港是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='蘆之湖 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='成川美術館', category='自然', description='成川美術館是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='蘆之湖 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='恩賜箱根公園', category='自然', description='恩賜箱根公園是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='蘆之湖 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='大涌谷黑蛋館', category='美食', description='大涌谷黑蛋館是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1800, stay_minutes=70, steps_estimate=900, tags='美食,休息' WHERE name='大涌谷 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='箱根空中纜車大涌谷站', category='展望', description='箱根空中纜車大涌谷站是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='大涌谷 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='箱根地質博物館', category='文化', description='箱根地質博物館是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='大涌谷 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='姥子溫泉', category='美食', description='姥子溫泉是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1800, stay_minutes=70, steps_estimate=900, tags='美食,休息' WHERE name='大涌谷 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='早雲山站', category='文化', description='早雲山站是箱根的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='大涌谷 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='日光東照宮', category='文化', description='日光東照宮是日光的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='日光東照宮 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='日光山輪王寺', category='文化', description='日光山輪王寺是日光的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='日光東照宮 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='二荒山神社', category='文化', description='二荒山神社是日光的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='日光東照宮 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='神橋', category='文化', description='神橋是日光的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='日光東照宮 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='日光田母澤御用邸紀念公園', category='自然', description='日光田母澤御用邸紀念公園是日光的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='日光東照宮 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='華嚴瀑布', category='文化', description='華嚴瀑布是日光的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='中禪寺湖 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='中禪寺湖遊覽船', category='文化', description='中禪寺湖遊覽船是日光的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='中禪寺湖 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='英國大使館別莊紀念公園', category='自然', description='英國大使館別莊紀念公園是日光的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='中禪寺湖 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='義大利大使館別莊紀念公園', category='自然', description='義大利大使館別莊紀念公園是日光的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='中禪寺湖 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='明智平展望台', category='展望', description='明智平展望台是日光的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='中禪寺湖 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='成田山新勝寺', category='文化', description='成田山新勝寺是千葉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='成田山新勝寺 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='成田山表參道', category='文化', description='成田山表參道是千葉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='成田山新勝寺 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='成田山公園', category='自然', description='成田山公園是千葉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='成田山新勝寺 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='成田羊羹資料館', category='美食', description='成田羊羹資料館是千葉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1800, stay_minutes=70, steps_estimate=900, tags='美食,休息' WHERE name='成田山新勝寺 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='AEON Mall 成田', category='購物', description='AEON Mall 成田是千葉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='成田山新勝寺 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='幕張海濱公園', category='自然', description='幕張海濱公園是千葉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='幕張海濱 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='ZOZO Marine Stadium', category='文化', description='ZOZO Marine Stadium是千葉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='幕張海濱 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='三井 Outlet Park 幕張', category='購物', description='三井 Outlet Park 幕張是千葉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='幕張海濱 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='幕張 Messe', category='文化', description='幕張 Messe是千葉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='幕張海濱 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='AEON Mall 幕張新都心', category='購物', description='AEON Mall 幕張新都心是千葉的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='幕張海濱 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京迪士尼樂園', category='文化', description='東京迪士尼樂園是舞濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=9400, stay_minutes=240, steps_estimate=1300, tags='文化,參觀' WHERE name='東京迪士尼周邊 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東京迪士尼海洋', category='文化', description='東京迪士尼海洋是舞濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=9400, stay_minutes=240, steps_estimate=1300, tags='文化,參觀' WHERE name='東京迪士尼周邊 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='迪士尼度假區線', category='文化', description='迪士尼度假區線是舞濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=9400, stay_minutes=240, steps_estimate=1300, tags='文化,參觀' WHERE name='東京迪士尼周邊 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Bon Voyage', category='購物', description='Bon Voyage是舞濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='東京迪士尼周邊 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Tokyo Disneyland Hotel', category='文化', description='Tokyo Disneyland Hotel是舞濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='東京迪士尼周邊 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Ikspiari', category='文化', description='Ikspiari是舞濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='イクスピアリ 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='舞濱 Amphitheater', category='文化', description='舞濱 Amphitheater是舞濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='イクスピアリ 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Disney Ambassador Hotel', category='文化', description='Disney Ambassador Hotel是舞濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='イクスピアリ 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='浦安市運動公園', category='自然', description='浦安市運動公園是舞濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='イクスピアリ 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='舞濱站前廣場', category='文化', description='舞濱站前廣場是舞濱的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='イクスピアリ 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='高尾山纜車清滝站', category='展望', description='高尾山纜車清滝站是高尾山的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='高尾山口 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='高尾 599 Museum', category='文化', description='高尾 599 Museum是高尾山的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='高尾山口 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='TAKAO 599 CAFE', category='美食', description='TAKAO 599 CAFE是高尾山的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1800, stay_minutes=70, steps_estimate=900, tags='美食,休息' WHERE name='高尾山口 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='高尾山 Trick Art Museum', category='文化', description='高尾山 Trick Art Museum是高尾山的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='高尾山口 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='高尾山口站溫泉極樂湯', category='美食', description='高尾山口站溫泉極樂湯是高尾山的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1800, stay_minutes=70, steps_estimate=900, tags='美食,休息' WHERE name='高尾山口 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='高尾山藥王院', category='文化', description='高尾山藥王院是高尾山的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='高尾山藥王院 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='高尾山頂展望台', category='自然', description='高尾山頂展望台是高尾山的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='高尾山藥王院 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='高尾山猴園野草園', category='文化', description='高尾山猴園野草園是高尾山的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='高尾山藥王院 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='吊橋路線四號路', category='文化', description='吊橋路線四號路是高尾山的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='高尾山藥王院 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='稻荷山路線展望點', category='展望', description='稻荷山路線展望點是高尾山的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='高尾山藥王院 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='井之頭恩賜公園', category='自然', description='井之頭恩賜公園是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='井之頭公園 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='井之頭自然文化園', category='文化', description='井之頭自然文化園是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='井之頭公園 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='井之頭池七井橋', category='自然', description='井之頭池七井橋是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='井之頭公園 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='三鷹之森吉卜力美術館', category='文化', description='三鷹之森吉卜力美術館是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='井之頭公園 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='弁財天井之頭', category='文化', description='弁財天井之頭是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='井之頭公園 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='吉祥寺 Sunroad 商店街', category='購物', description='吉祥寺 Sunroad 商店街是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='吉祥寺商店街 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Harmonica 橫丁', category='購物', description='Harmonica 橫丁是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='吉祥寺商店街 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Coppice 吉祥寺', category='購物', description='Coppice 吉祥寺是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='吉祥寺商店街 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='東急百貨店吉祥寺店', category='購物', description='東急百貨店吉祥寺店是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='吉祥寺商店街 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='Kirarina 京王吉祥寺', category='購物', description='Kirarina 京王吉祥寺是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1500, tags='購物,逛街' WHERE name='吉祥寺商店街 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='三鷹之森吉卜力美術館', category='文化', description='三鷹之森吉卜力美術館是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='三鷹吉卜力周邊 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='風之散步道', category='自然', description='風之散步道是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='三鷹吉卜力周邊 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='三鷹市山本有三紀念館', category='文化', description='三鷹市山本有三紀念館是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='三鷹吉卜力周邊 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='井之頭公園西園', category='自然', description='井之頭公園西園是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='三鷹吉卜力周邊 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='三鷹跨線橋跡周邊', category='文化', description='三鷹跨線橋跡周邊是三鷹吉祥寺的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='三鷹吉卜力周邊 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='河口湖站', category='文化', description='河口湖站是河口湖的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='河口湖站 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='富士山全景纜車', category='展望', description='富士山全景纜車是河口湖的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='河口湖站 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='河口湖遊覽船 Appare', category='文化', description='河口湖遊覽船 Appare是河口湖的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='河口湖站 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='河口湖音樂與森林美術館', category='文化', description='河口湖音樂與森林美術館是河口湖的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='河口湖站 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='河口湖大橋', category='展望', description='河口湖大橋是河口湖的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1500, stay_minutes=70, steps_estimate=1000, tags='展望,拍照' WHERE name='河口湖站 展望拍照點' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='大石公園', category='自然', description='大石公園是河口湖的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='河口湖大石公園 散步路線' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='河口湖自然生活館', category='文化', description='河口湖自然生活館是河口湖的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='河口湖大石公園 美食小店' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='久保田一竹美術館', category='文化', description='久保田一竹美術館是河口湖的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=1200, stay_minutes=90, steps_estimate=1300, tags='文化,參觀' WHERE name='河口湖大石公園 文化參訪' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='八木崎公園', category='自然', description='八木崎公園是河口湖的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='河口湖大石公園 購物街區' AND tags LIKE '%extended-seed-20260608%';
UPDATE spots SET name='河口湖北岸步道', category='自然', description='河口湖北岸步道是河口湖的明確景點，適合和同區域景點一起安排，減少跨區移動。', cost_yen=0, stay_minutes=80, steps_estimate=1900, tags='散步,戶外' WHERE name='河口湖大石公園 展望拍照點' AND tags LIKE '%extended-seed-20260608%';


-- Mail system tables, using the same database
DROP TABLE IF EXISTS send_log;
DROP TABLE IF EXISTS recipients;
CREATE TABLE recipients (
  no INT AUTO_INCREMENT PRIMARY KEY,
  email VARCHAR(255) NOT NULL UNIQUE,
  name VARCHAR(100) DEFAULT '',
  status ENUM('active', 'unsubscribed') DEFAULT 'active',
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE send_log (
  id INT AUTO_INCREMENT PRIMARY KEY,
  recipient_id INT NULL,
  email VARCHAR(255),
  subject VARCHAR(500),
  status ENUM('success', 'failed') DEFAULT 'success',
  sent_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  error_message TEXT,
  CONSTRAINT fk_send_log_recipient FOREIGN KEY (recipient_id) REFERENCES recipients(no) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT IGNORE INTO recipients (email, name) VALUES
('test1@example.com', '測試用戶一'),
('test2@example.com', '測試用戶二'),
('test3@example.com', '測試用戶三');
