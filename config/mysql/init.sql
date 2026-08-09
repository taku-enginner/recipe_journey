-- 本番の MySQL を初回に立ち上げたとき一度だけ流れる（docker-entrypoint-initdb.d）。
-- primary は accessory の MYSQL_DATABASE が作るので、ここでは solid_* の3つを作る。
-- 既にデータがある状態で再実行されることはない（初回のみ実行される仕組み）。
CREATE DATABASE IF NOT EXISTS recipe_journey_production_cache
  CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS recipe_journey_production_queue
  CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS recipe_journey_production_cable
  CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
