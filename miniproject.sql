CREATE VIEW view_user_info AS
SELECT user_id, username, email, created_at
FROM Users;

SELECT * FROM view_user_info;

drop procedure if exists sp_add_user;
DELIMITER //
CREATE PROCEDURE sp_add_user(
		IN p_username VARCHAR(50), 
        IN p_password VARCHAR(255), 
        IN p_email VARCHAR(100)
)
BEGIN
    IF EXISTS (
		SELECT 1
        FROM Users
        WHERE p_username = username OR email = p_email
    )
    THEN 
		SIGNAL SQLSTATE "45000" SET MESSAGE_TEXT = "Loi: Email hoac ten dang nhap bi trung";
	ELSE
		INSERT INTO Users (username, password, email)
        VALUES
			(p_username, p_password, p_email);
	END IF;
END
// DELIMITER ;

CALL sp_add_user ('Himass', 'mvppgs', 'himass@gmail.com');

DELIMITER //
CREATE TRIGGER tg_after_like_insert
AFTER INSERT
ON Likes
FOR EACH ROW
BEGIN
	UPDATE Posts
    SET like_count = like_count + 1
    WHERE post_id = NEW.post_id;
END
// DELIMITER ;

DELIMITER //
CREATE TRIGGER tg_after_like_delete
AFTER DELETE
ON Likes
FOR EACH ROW
BEGIN
	UPDATE Posts
    SET like_count = 
		CASE
			WHEN like_count > 0 THEN like_count - 1
            ELSE 0
        END
    WHERE post_id = OLD.post_id;
END
// DELIMITER ;

DELIMITER //
CREATE TRIGGER tg_after_comment_insert
AFTER INSERT
ON Likes
FOR EACH ROW
BEGIN
	UPDATE Posts
    SET comment_count = comment_count + 1
    WHERE post_id = NEW.post_id;
END
// DELIMITER ;

DELIMITER //
CREATE TRIGGER tg_after_comment_delete
AFTER DELETE
ON Likes
FOR EACH ROW
BEGIN
	UPDATE Posts
    SET comment_count = 
		CASE
			WHEN comment_count > 0 THEN comment_count - 1
            ELSE 0
        END
    WHERE post_id = OLD.post_id;
END
// DELIMITER ;

SELECT * FROM Posts;

DELIMITER //
CREATE PROCEDURE sp_user_activity_report()
BEGIN
    SELECT 
        u.user_id,
        u.username,
        COUNT(DISTINCT p.post_id) AS total_posts,
        COUNT(DISTINCT l.like_id) AS total_likes,
        COUNT(DISTINCT c.comment_id) AS total_comments
    FROM users u
    JOIN posts p ON u.user_id = p.user_id
    LEFT JOIN likes l ON u.user_id = l.user_id
    LEFT JOIN comments c ON u.user_id = c.user_id
    GROUP BY u.user_id, u.username
    ORDER BY u.user_id;
END //
DELIMITER ;

CALL sp_user_activity_report();


DELIMITER //
CREATE PROCEDURE sp_delete_user(IN p_user_id INT)
BEGIN
    -- xử lý lỗi
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;

    END;

    START TRANSACTION;

    DELETE FROM likes
    WHERE user_id = p_user_id;

    DELETE FROM likes
    WHERE post_id IN (
        SELECT post_id
        FROM posts
        WHERE user_id = p_user_id
    );

    DELETE FROM comments
    WHERE user_id = p_user_id;

    DELETE FROM comments
    WHERE post_id IN (
        SELECT post_id
        FROM posts
        WHERE user_id = p_user_id
    );

    DELETE FROM friends
    WHERE user_id = p_user_id
       OR friend_id = p_user_id;

    DELETE FROM posts
    WHERE user_id = p_user_id;

    DELETE FROM users
    WHERE user_id = p_user_id;

    COMMIT;
END //
DELIMITER ;

DELIMITER //
CREATE TRIGGER tg_before_friend_insert
BEFORE INSERT
ON friends
FOR EACH ROW
BEGIN
    IF NEW.user_id = NEW.friend_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Khong the tu ket ban voi chinh minh';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM friends
        WHERE user_id = NEW.user_id
          AND friend_id = NEW.friend_id
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loi moi da ton tai';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM friends
        WHERE user_id = NEW.friend_id
          AND friend_id = NEW.user_id
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lời mời đảo chiều';
    END IF;
END //

DELIMITER ;