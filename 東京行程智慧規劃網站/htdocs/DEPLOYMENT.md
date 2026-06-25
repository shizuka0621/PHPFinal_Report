# 東京行程智慧規劃網站上架教學

這份專案已整理成可直接放到 PHP + MySQL 主機執行的版本。正式上架後網址會像：

```text
https://你的網域/
https://你的網域/tokyo-trip-planner/
```

實際網址取決於你把資料夾放在主機的哪個位置。

## 一、主機需求

請選擇支援以下條件的主機：

- PHP 8.1 以上
- MySQL 或 MariaDB
- 可使用 phpMyAdmin 匯入 SQL
- 可上傳整個資料夾到 `public_html`、`www` 或主機指定的網站根目錄
- 若要使用 Gmail 寄信，主機需要允許連線到 `smtp.gmail.com:465`

## 二、上傳檔案

1. 解壓縮 `tokyo-trip-planner-production.zip`
2. 將解壓後的所有檔案上傳到主機網站目錄，例如：

```text
public_html/
```

或如果你想放在子資料夾：

```text
public_html/tokyo-trip-planner/
```

上傳後，專案內應該要看得到：

```text
index.php
dashboard.php
mail_system/
assets/
database_production.sql
```

## 三、建立資料庫

1. 進入主機控制台
2. 建立一個 MySQL 資料庫
3. 建立或取得資料庫使用者、密碼
4. 打開 phpMyAdmin
5. 選擇你剛建立的資料庫
6. 匯入 `database_production.sql`

匯入後會建立：

- 使用者、行程、景點、偏好設定等旅遊系統資料表
- 300 筆以上景點資料
- 寄信系統的 `recipients`、`send_log`

## 四、修改資料庫設定

打開 `config.php`，把這幾行改成主機提供的資料：

```php
define('DB_HOST', env_value('TOKYO_DB_HOST', '主機資料庫位址'));
define('DB_NAME', env_value('TOKYO_DB_NAME', '資料庫名稱'));
define('DB_USER', env_value('TOKYO_DB_USER', '資料庫帳號'));
define('DB_PASS', env_value('TOKYO_DB_PASS', '資料庫密碼'));
```

常見情況：

- cPanel 主機的 `DB_HOST` 多半是 `localhost`
- 有些主機會給一串資料庫主機名稱，例如 `sqlXXX.host.com`
- 資料庫名稱與帳號可能會自動加上主機帳號前綴

## 五、資料夾權限

寄送行程 PDF 會暫存在：

```text
mail_system/tmp_uploads/
```

如果按「傳送行程」時出現無法產生附件，請在主機檔案管理員把這個資料夾權限設成可寫入。

常見設定：

```text
755
```

若仍不能寫入，再改成：

```text
775
```

## 六、登入測試

上傳完成後開啟你的網址，例如：

```text
https://你的網域/
```

測試帳號：

```text
管理者：admin / 0000
一般使用者：demo / 1234
```

登入後請測試：

1. 產生行程
2. 加入景點
3. 查看地圖
4. 按「分析」查看 Google Charts
5. 按「傳送行程」跳到寄信系統
6. 確認寄信系統顯示已自動附加 PDF 行程

## 七、寄信設定

寄信系統使用 Gmail SMTP。

在寄信頁面輸入：

- Gmail 帳號
- Google 應用程式密碼
- 寄件人名稱

注意：不能填一般 Gmail 登入密碼，需要到 Google 帳號產生「應用程式密碼」。

如果主機擋住 SMTP，寄信會失敗，但旅遊系統、分析圖表、PDF 產生仍可正常使用。

## 八、正式上線前建議

請登入 admin 後：

1. 新增自己的管理者帳號
2. 刪除或修改預設 `admin / 0000`
3. 刪除測試收件人 `test1@example.com` 等資料
4. 確認 `database_production.sql` 不要放在公開下載位置

本專案已附 `.htaccess` 阻擋直接下載 `.sql`、`.zip`、`.7z`、`.md` 等檔案；但仍建議上線後把 SQL 檔移到主機非公開目錄保存。
