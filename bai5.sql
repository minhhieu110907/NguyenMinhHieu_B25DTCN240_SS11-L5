DROP DATABASE hospital_management;
CREATE DATABASE hospital_management;
USE hospital_management;


CREATE TABLE Department (
    Dept_ID INT PRIMARY KEY,
    Dept_Name VARCHAR(100)
);

CREATE TABLE Bed (
    Bed_ID INT PRIMARY KEY,
    Dept_ID INT,
    Is_Occupied BOOLEAN DEFAULT FALSE,
    FOREIGN KEY (Dept_ID) REFERENCES Department(Dept_ID)
);

CREATE TABLE Patient (
    Patient_ID INT PRIMARY KEY,
    Name VARCHAR(100),
    Bed_ID INT,
    Status VARCHAR(20) DEFAULT 'Active', -- Active / Completed
    FOREIGN KEY (Bed_ID) REFERENCES Bed(Bed_ID)
);

INSERT INTO Department (Dept_ID, Dept_Name) VALUES
(1, 'Khoa Nội'),
(2, 'Khoa Ngoại'),
(3, 'Khoa Nhi'),
(4, 'Khoa Tim Mạch'),
(5, 'Khoa Cấp Cứu');


INSERT INTO Bed (Bed_ID, Dept_ID, Is_Occupied) VALUES
(101, 1, TRUE),
(102, 2, FALSE),
(103, 3, TRUE),
(104, 4, FALSE),
(105, 5, TRUE);


INSERT INTO Patient (Patient_ID, Name, Bed_ID, Status) VALUES
(1001, 'Nguyen Van A', 101, 'Active'),
(1002, 'Tran Thi B', 103, 'Completed'),
(1003, 'Le Van C', 105, 'Active'),
(1004, 'Pham Thi D', 101, 'Completed'),
(1005, 'Hoang Van E', 103, 'Active');

DELIMITER $$

CREATE PROCEDURE FindAvailableBed(
    IN p_Dept_ID INT,
    OUT p_Bed_ID INT,
    OUT p_Status_Message VARCHAR(255)
)
BEGIN
    DECLARE v_Bed_ID INT;
    
    SELECT Bed_ID INTO v_Bed_ID
    FROM Bed
    WHERE Dept_ID = p_Dept_ID AND Is_Occupied = FALSE
    ORDER BY Bed_ID
    LIMIT 1;

    IF v_Bed_ID IS NOT NULL THEN
        SET p_Bed_ID = v_Bed_ID;
        SET p_Status_Message = 'Success';
    ELSE
        SET p_Bed_ID = NULL;
        SET p_Status_Message = CONCAT('Từ chối: Khoa ', (SELECT Dept_Name FROM Department WHERE Dept_ID = p_Dept_ID),
                                      ' đã hết giường');
    END IF;
END$$

DELIMITER ;

DELIMITER $$

DELIMITER $$

CREATE PROCEDURE TransferPatientOneClick(
    IN p_Patient_ID INT,
    IN p_Dept_ID INT,
    OUT p_New_Bed_ID INT,
    OUT p_Status_Message VARCHAR(255)
)
BEGIN
    DECLARE v_Current_Bed INT;
    DECLARE v_Patient_Status VARCHAR(20);
    DECLARE v_Find_Bed_Status VARCHAR(255);

    SELECT Bed_ID, Status INTO v_Current_Bed, v_Patient_Status
    FROM Patient
    WHERE Patient_ID = p_Patient_ID;

    IF v_Patient_Status IS NULL THEN
        SET p_New_Bed_ID = NULL;
        SET p_Status_Message = 'Bệnh nhân không tồn tại';
    ELSEIF v_Patient_Status = 'Completed' THEN
        SET p_New_Bed_ID = NULL;
        SET p_Status_Message = 'Bệnh nhân đã xuất viện, không thể chuyển khoa';
    ELSEIF NOT EXISTS (SELECT 1 FROM Department WHERE Dept_ID = p_Dept_ID) THEN
        SET p_New_Bed_ID = NULL;
        SET p_Status_Message = 'Khoa không tồn tại';
    ELSE
        CALL FindAvailableBed(p_Dept_ID, p_New_Bed_ID, v_Find_Bed_Status);

        IF p_New_Bed_ID IS NULL THEN
            SET p_Status_Message = v_Find_Bed_Status;
        ELSE
            -- Kiểm tra giường có còn trống trước khi gán
            IF EXISTS (SELECT 1 FROM Bed WHERE Bed_ID = p_New_Bed_ID AND Is_Occupied = FALSE) THEN
                UPDATE Bed SET Is_Occupied = TRUE WHERE Bed_ID = p_New_Bed_ID;
                UPDATE Bed SET Is_Occupied = FALSE WHERE Bed_ID = v_Current_Bed;
                UPDATE Patient SET Bed_ID = p_New_Bed_ID WHERE Patient_ID = p_Patient_ID;

                SET p_Status_Message = CONCAT('Chuyển khoa thành công. Giường mới: ', p_New_Bed_ID);
            ELSE
                -- Giường đã bị chiếm
                SET p_New_Bed_ID = NULL;
                SET p_Status_Message = 'Giường vừa được chiếm, vui lòng thử lại';
            END IF;
        END IF;
    END IF;

END$$

DELIMITER ;

-- Chuyển khoa thành công
CALL TransferPatientOneClick(1, 101, @Bed_ID, @Status);
SELECT @Bed_ID, @Status;

-- Bẫy hết giường trống
CALL TransferPatientOneClick(2, 102, @Bed_ID, @Status);
SELECT @Bed_ID, @Status;

-- Bẫy bệnh nhân đã xuất viện
CALL TransferPatientOneClick(3, 101, @Bed_ID, @Status);
SELECT @Bed_ID, @Status;

-- Chuyển vào Khoa không tồn tại
CALL TransferPatientOneClick(4, 999, @Bed_ID, @Status);
SELECT @Bed_ID, @Status;