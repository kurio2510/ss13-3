USE rikkeiclinicdb;
-- I. Phân tích & Giải pháp:
-- 1. Đề xuất bảng Price_Changes_Log
CREATE TABLE Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT NOT NULL,
    old_price DECIMAL(18,2) NOT NULL,
    new_price DECIMAL(18,2) NOT NULL,
    change_type VARCHAR(20) NOT NULL,
    difference_amount DECIMAL(18,2) NOT NULL,
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (medicine_id) REFERENCES Medicines(medicine_id)
);
-- 2. Thời điểm kích hoạt Trigger dùng BEFORE UPDATE
-- 3. Luồng xử lý OLD / NEW
-- Trường hợp tăng giá
-- NEW.price > OLD.price
-- Ghi log:
-- Trạng thái = 'TĂNG GIÁ'
-- Chênh lệch = NEW.price - OLD.price
-- Trường hợp giảm giá
-- NEW.price < OLD.price
-- Ghi log:
-- Trạng thái = 'GIẢM GIÁ'
-- Chênh lệch = OLD.price - NEW.price
-- Trường hợp giá không đổi
-- NEW.price = OLD.price
-- Không ghi log.
-- Trường hợp giá âm hoặc bằng 0
-- NEW.price <= 0
-- Chặn UPDATE.
-- Báo lỗi:
-- 'Lỗi: Giá thuốc mới không hợp lệ'

-- II. Triển khai:
-- 1. Tạo bảng LOG
CREATE TABLE Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT NOT NULL,
    old_price DECIMAL(18,2) NOT NULL,
    new_price DECIMAL(18,2) NOT NULL,
    change_type VARCHAR(20) NOT NULL,
    difference_amount DECIMAL(18,2) NOT NULL,
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (medicine_id) REFERENCES Medicines(medicine_id)
); 
-- 2. Tạo Trigger rào chắn
 DELIMITER //

CREATE TRIGGER TrackMedicinePriceChanges
BEFORE UPDATE ON Medicines
FOR EACH ROW
BEGIN
    IF NEW.price <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Giá thuốc mới không hợp lệ';
    END IF;
    IF NEW.price <> OLD.price THEN
        IF NEW.price > OLD.price THEN
            INSERT INTO Price_Changes_Log (
                medicine_id,
                old_price,
                new_price,
                change_type,
                difference_amount
            )
            VALUES (
                OLD.medicine_id,
                OLD.price,
                NEW.price,
                'TĂNG GIÁ',
                NEW.price - OLD.price
            );
        ELSE
            INSERT INTO Price_Changes_Log (
                medicine_id,
                old_price,
                new_price,
                change_type,
                difference_amount
            )
            VALUES (
                OLD.medicine_id,
                OLD.price,
                NEW.price,
                'GIẢM GIÁ',
                OLD.price - NEW.price
            );
        END IF;
    END IF;
END //

DELIMITER ;

-- III. Kiểm thử
-- 1. Tăng giá hợp lệ
UPDATE Medicines
SET price = 18000
WHERE medicine_id = 1;
-- 2. Giảm giá hợp lệ 
UPDATE Medicines
SET price = 12000
WHERE medicine_id = 1;
-- 3. Cập nhật tồn kho — không đổi giá 
UPDATE Medicines
SET stock = 150
WHERE medicine_id = 1;
-- 4. Nhập giá âm — bị chặn
UPDATE Medicines
SET price = -5000
WHERE medicine_id = 1; 