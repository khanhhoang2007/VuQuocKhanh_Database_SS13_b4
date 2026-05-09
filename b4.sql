-- phần a: phân tích kỹ thuật

-- cần tạo 2 trigger
-- trigger 1 dùng cho before insert
-- trigger 2 dùng cho before update

-- dùng before để chặn dữ liệu trước khi ghi xuống database

-- điều kiện kiểm tra trùng lịch
-- cùng doctor_id
-- cùng appointment_date
-- status khác cancelled

-- ngoại lệ 1
-- các lịch cancelled được xem là khung giờ trống
-- nên where phải có điều kiện status<>'cancelled'

-- ngoại lệ 2
-- khi update chính bản ghi hiện tại
-- phải loại trừ appointment_id hiện tại ra khỏi kiểm tra
-- dùng điều kiện appointment_id<>old.appointment_id

create database rikkeiclinicdb;
use rikkeiclinicdb;

-- tạo bảng employees
create table employees(
    employee_id int primary key,
    full_name varchar(100) not null
);

-- tạo bảng patients
create table patients(
    patient_id int primary key,
    full_name varchar(100) not null
);

-- tạo bảng appointments
create table appointments(
    appointment_id int primary key,
    patient_id int not null,
    doctor_id int not null,
    appointment_date datetime not null,
    status varchar(20) not null default 'pending',
    foreign key(patient_id) references patients(patient_id),
    foreign key(doctor_id) references employees(employee_id)
);

-- dữ liệu mẫu employees
insert into employees(employee_id,full_name) values
(101,'dr hoang minh'),
(102,'dr lan anh');

-- dữ liệu mẫu patients
insert into patients(patient_id,full_name) values
(1,'nguyen van an'),
(2,'tran thi binh'),
(3,'le hoang cuong');

-- dữ liệu mẫu appointments
insert into appointments(appointment_id,patient_id,doctor_id,appointment_date,status) values
(1001,1,101,'2026-06-10 08:00:00','pending'),
(1002,2,101,'2026-06-10 09:00:00','cancelled');

DELIMITER //

-- trigger kiểm tra khi insert
create trigger trg_prevent_double_booking_insert
before insert on appointments
for each row
begin

    declare total int;

    select count(*)
    into total
    from appointments
    where doctor_id=new.doctor_id
    and appointment_date=new.appointment_date
    and status<>'cancelled';

    if total>0 then
        signal sqlstate '45000'
        set message_text='loi: bac si da co lich hen vao khung gio nay';
    end if;

end //

DELIMITER ;

DELIMITER //

-- trigger kiểm tra khi update
create trigger trg_prevent_double_booking_update
before update on appointments
for each row
begin

    declare total int;

    select count(*)
    into total
    from appointments
    where doctor_id=new.doctor_id
    and appointment_date=new.appointment_date
    and status<>'cancelled'
    and appointment_id<>old.appointment_id;

    if total>0 then
        signal sqlstate '45000'
        set message_text='loi: bac si da co lich hen vao khung gio nay';
    end if;

end //

DELIMITER ;

-- phần b: kiểm thử nghiệm thu

-- 1. lịch mới ở khung giờ trống
-- thành công
insert into appointments(
    appointment_id,
    patient_id,
    doctor_id,
    appointment_date,
    status
)
values(
    1003,
    3,
    101,
    '2026-06-10 10:00:00',
    'pending'
);

-- 2. lịch mới trùng giờ với ca pending
-- bị chặn
insert into appointments(
    appointment_id,
    patient_id,
    doctor_id,
    appointment_date,
    status
)
values(
    1004,
    2,
    101,
    '2026-06-10 08:00:00',
    'pending'
);

-- 3. lịch mới trùng giờ với ca cancelled
-- thành công
insert into appointments(
    appointment_id,
    patient_id,
    doctor_id,
    appointment_date,
    status
)
values(
    1005,
    3,
    101,
    '2026-06-10 09:00:00',
    'pending'
);

-- 4. cập nhật trạng thái pending sang completed
-- thành công
update appointments
set status='completed'
where appointment_id=1001;

-- xem dữ liệu
select * from appointments;