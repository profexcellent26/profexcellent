-- Teacher ↔ student/parent direct messages (DM). Run conversations before messages (FK).

CREATE TABLE IF NOT EXISTS teacher_conversations (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  teacher_id INT UNSIGNED NOT NULL COMMENT 'enseignants.id',
  participant_id INT UNSIGNED NOT NULL COMMENT 'etudiants.id (or future parent row)',
  participant_role ENUM('student','parent') NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY unique_conv (teacher_id, participant_id, participant_role),
  INDEX idx_tc_teacher (teacher_id),
  INDEX idx_tc_participant (participant_id)
);

CREATE TABLE IF NOT EXISTS teacher_messages (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  conversation_id INT UNSIGNED NOT NULL,
  sender_id INT UNSIGNED NOT NULL COMMENT 'users.id',
  sender_role ENUM('teacher','student','parent') NOT NULL,
  content TEXT NOT NULL,
  attachment_url VARCHAR(1024) NULL,
  sent_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  is_read TINYINT(1) DEFAULT 0,
  INDEX idx_tm_conv (conversation_id),
  FOREIGN KEY (conversation_id) REFERENCES teacher_conversations(id) ON DELETE CASCADE
);
