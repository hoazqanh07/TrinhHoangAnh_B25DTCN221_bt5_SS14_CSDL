DROP DATABASE IF EXISTS RikkeiClinicDB;
CREATE DATABASE RikkeiClinicDB;
USE RikkeiClinicDB;

-- Patients
CREATE TABLE Patients (
    patient_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) UNIQUE NOT NULL,
    date_of_birth DATE
);

-- Employees
CREATE TABLE Employees (
    employee_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    position VARCHAR(50) NOT NULL,
    salary DECIMAL(18,2) NOT NULL
);

-- Departments
CREATE TABLE Departments (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL
);

-- Beds
CREATE TABLE Beds (
    bed_id INT PRIMARY KEY,
    dept_id INT NOT NULL,
    patient_id INT DEFAULT NULL,
    FOREIGN KEY (dept_id) REFERENCES Departments(dept_id),
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

-- Appointments
CREATE TABLE Appointments (
    appointment_id INT PRIMARY KEY AUTO_INCREMENT,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    appointment_date DATETIME NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES Employees(employee_id)
);


-- Patients
INSERT INTO Patients VALUES
(1, 'Nguyen Van An', '0901111222', '1990-05-15'),
(2, 'Tran Thi Binh', '0912222333', '1985-08-20'),
(3, 'Le Hoang Cuong', '0923333444', '2000-12-01'),
(4, 'Pham Gia Bao', '0934444555', '1998-10-12');

-- Employees
INSERT INTO Employees VALUES
(101, 'Dr. Hoang Minh', 'Doctor', 20000),
(102, 'Dr. Lan Anh', 'Doctor', 25000);

-- Departments
INSERT INTO Departments VALUES
(1, 'Khoa Ngoai'),
(2, 'Khoa Noi'),
(3, 'Khoa ICU');

-- Beds
INSERT INTO Beds VALUES
(101, 1, 1),      -- bệnh nhân 1 đang nội trú
(102, 1, NULL),   -- giường trống
(201, 2, NULL),   -- giường trống
(301, 3, 2);      -- bệnh nhân 2 đang nội trú

-- PROCEDURE PHỤ
-- TÌM GIƯỜNG TRỐNG

DROP PROCEDURE IF EXISTS FindEmptyBed;

DELIMITER //

CREATE PROCEDURE FindEmptyBed(
    IN p_department_id INT,
    OUT p_bed_id INT
)
BEGIN

    SELECT bed_id
    INTO p_bed_id
    FROM Beds
    WHERE dept_id = p_department_id
    AND patient_id IS NULL
    LIMIT 1;

END //

DELIMITER ;

DROP PROCEDURE IF EXISTS AdmitPatient;

DELIMITER //
CREATE PROCEDURE AdmitPatient(
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_appointment_date DATETIME,
    IN p_department_id INT,
    OUT p_message VARCHAR(255)
)
BEGIN

    DECLARE v_bed_id INT;
    DECLARE v_patient_count INT;
    DECLARE v_department_count INT;

    -- Nếu lỗi SQL
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;

        SET p_message = 'Transaction failed';
    END;

    START TRANSACTION;
    -- BỆNH NHÂN ĐANG NỘI TRÚ
    SELECT COUNT(*)
    INTO v_patient_count
    FROM Beds
    WHERE patient_id = p_patient_id;
    IF v_patient_count > 0 THEN
        ROLLBACK;
        SET p_message = 'Rejected: Patient is already admitted';
    ELSE
        -- KHOA CÓ TỒN TẠI
        SELECT COUNT(*)
        INTO v_department_count
        FROM Departments
        WHERE dept_id = p_department_id;

        IF v_department_count = 0 THEN
            ROLLBACK;
            SET p_message = 'Rejected: Department does not exist';
        ELSE
            -- GỌI PROCEDURE PHỤ TÌM GIƯỜNG
            CALL FindEmptyBed(
                p_department_id,
                v_bed_id
            );
            -- hết giường
            IF v_bed_id IS NULL THEN
                ROLLBACK;
                SET p_message =
                'Rejected: No empty beds available';
            ELSE
                -- TẠO LỊCH KHÁM
                INSERT INTO Appointments(
                    patient_id,
                    doctor_id,
                    appointment_date,
                    status
                )
                VALUES(
                    p_patient_id,
                    p_doctor_id,
                    p_appointment_date,
                    'Pending'
                );
                -- gán giường
                UPDATE Beds
                SET patient_id = p_patient_id
                WHERE bed_id = v_bed_id;
                
                COMMIT;
                SET p_message =
                CONCAT('ission successful - Bed assigned: ',v_bed_id);
            END IF;
        END IF;
    END IF;
END //
DELIMITER ;

-- NHẬP VIỆN THÀNH CÔNG
SET @msg = '';

CALL AdmitPatient(3, 101, '2026-06-15 09:00:00', 2, @msg);

SELECT @msg AS Message;

-- Lấp đầy giường khoa 3
UPDATE Beds
SET patient_id = 4
WHERE bed_id = 301;

SET @msg = '';

CALL AdmitPatient(4, 101, '2026-06-15 10:00:00', 3, @msg);

SELECT @msg AS Message;

-- BỆNH NHÂN ĐANG NỘI TRÚ

SET @msg = '';

CALL AdmitPatient(1, 102, '2026-06-16 08:00:00', 2, @msg);

SELECT @msg AS Message;

-- KHOA KHÔNG TỒN TẠI

SET @msg = '';

CALL AdmitPatient(4, 101, '2026-06-17 09:00:00', 99,@msg);

SELECT @msg AS Message;

SELECT * FROM Beds;

SELECT * FROM Appointments;

