CREATE TABLE dms (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  telegram_username VARCHAR(64) NULL,
  preferences TEXT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_dms_telegram_username (telegram_username)
);

CREATE TABLE players (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  telegram_username VARCHAR(64) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_players_telegram_username (telegram_username)
);

CREATE TABLE rooms (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  capacity SMALLINT UNSIGNED NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  UNIQUE KEY uq_rooms_name (name),
  CONSTRAINT chk_rooms_capacity CHECK (capacity > 0)
);

CREATE TABLE game_types (
  id TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(32) NOT NULL,
  name VARCHAR(64) NOT NULL,
  UNIQUE KEY uq_game_types_code (code),
  UNIQUE KEY uq_game_types_name (name)
);

CREATE TABLE ttrpg_systems (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  edition VARCHAR(80) NOT NULL DEFAULT '',
  UNIQUE KEY uq_ttrpg_systems_name_edition (name, edition)
);

CREATE TABLE time_slot_types (
  id TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(16) NOT NULL,
  name VARCHAR(32) NOT NULL,
  starts_at TIME NOT NULL,
  ends_at TIME NOT NULL,
  UNIQUE KEY uq_time_slot_types_code (code),
  CONSTRAINT chk_time_slot_types_range CHECK (starts_at < ends_at)
);

-- A reusable module definition. One-shot games need no series.
CREATE TABLE game_series (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(255) NOT NULL,
  game_type_id TINYINT UNSIGNED NOT NULL,
  dm_id BIGINT UNSIGNED NOT NULL,
  ttrpg_system_id BIGINT UNSIGNED NOT NULL,
  description TEXT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_game_series_type
    FOREIGN KEY (game_type_id) REFERENCES game_types(id),
  CONSTRAINT fk_game_series_dm
    FOREIGN KEY (dm_id) REFERENCES dms(id),
  CONSTRAINT fk_game_series_system
    FOREIGN KEY (ttrpg_system_id) REFERENCES ttrpg_systems(id)
);

-- A game is one scheduled or requested playable session.
CREATE TABLE games (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(255) NOT NULL,
  game_type_id TINYINT UNSIGNED NOT NULL,
  series_id BIGINT UNSIGNED NULL,
  dm_id BIGINT UNSIGNED NOT NULL,
  ttrpg_system_id BIGINT UNSIGNED NOT NULL,
  requested_start_at DATETIME NOT NULL,
  actual_start_at DATETIME NULL,
  actual_end_at DATETIME NULL,
  requested_player_count SMALLINT UNSIGNED NOT NULL,
  description TEXT NULL,
  warnings TEXT NULL,
  additional_info TEXT NULL,
  status ENUM('requested', 'scheduled', 'cancelled', 'completed') NOT NULL DEFAULT 'requested',
  telegram_message_id VARCHAR(100) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY ix_games_requested_start (requested_start_at),
  KEY ix_games_status_start (status, actual_start_at),
  CONSTRAINT fk_games_type
    FOREIGN KEY (game_type_id) REFERENCES game_types(id),
  CONSTRAINT fk_games_series
    FOREIGN KEY (series_id) REFERENCES game_series(id),
  CONSTRAINT fk_games_dm
    FOREIGN KEY (dm_id) REFERENCES dms(id),
  CONSTRAINT fk_games_system
    FOREIGN KEY (ttrpg_system_id) REFERENCES ttrpg_systems(id),
  CONSTRAINT chk_games_requested_players CHECK (requested_player_count > 0),
  CONSTRAINT chk_games_actual_range CHECK (
    (actual_start_at IS NULL AND actual_end_at IS NULL)
    OR
    (actual_start_at IS NOT NULL AND actual_end_at IS NOT NULL
      AND actual_end_at > actual_start_at
      AND DATE(actual_start_at) = DATE(actual_end_at))
  )
);

CREATE TABLE game_players (
  game_id BIGINT UNSIGNED NOT NULL,
  player_id BIGINT UNSIGNED NOT NULL,
  registration_status ENUM('registered', 'waitlisted', 'cancelled', 'attended', 'no_show')
    NOT NULL DEFAULT 'registered',
  registered_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (game_id, player_id),
  KEY ix_game_players_player (player_id),
  CONSTRAINT fk_game_players_game
    FOREIGN KEY (game_id) REFERENCES games(id) ON DELETE CASCADE,
  CONSTRAINT fk_game_players_player
    FOREIGN KEY (player_id) REFERENCES players(id)
);

CREATE TABLE series_players (
  series_id BIGINT UNSIGNED NOT NULL,
  player_id BIGINT UNSIGNED NOT NULL,
  joined_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  left_at TIMESTAMP NULL,
  PRIMARY KEY (series_id, player_id),
  KEY ix_series_players_player (player_id),
  CONSTRAINT fk_series_players_series
    FOREIGN KEY (series_id) REFERENCES game_series(id) ON DELETE CASCADE,
  CONSTRAINT fk_series_players_player
    FOREIGN KEY (player_id) REFERENCES players(id)
);

-- One row reserves a morning, evening, or all-day period.
CREATE TABLE room_slot_bookings (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  booking_date DATE NOT NULL,
  time_slot_type_id TINYINT UNSIGNED NOT NULL,
  room_id BIGINT UNSIGNED NOT NULL,
  game_id BIGINT UNSIGNED NOT NULL,
  -- Lookup IDs are fixed below: 1=morning, 2=evening, 3=all_day.
  -- These generated keys make all_day conflict with either half-day.
  morning_room_id BIGINT UNSIGNED GENERATED ALWAYS AS (
    CASE WHEN time_slot_type_id IN (1, 3) THEN room_id ELSE NULL END
  ) STORED,
  evening_room_id BIGINT UNSIGNED GENERATED ALWAYS AS (
    CASE WHEN time_slot_type_id IN (2, 3) THEN room_id ELSE NULL END
  ) STORED,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_room_slot (booking_date, time_slot_type_id, room_id),
  UNIQUE KEY uq_room_morning_occupancy (booking_date, morning_room_id),
  UNIQUE KEY uq_room_evening_occupancy (booking_date, evening_room_id),
  UNIQUE KEY uq_game_slot (game_id, booking_date, time_slot_type_id),
  KEY ix_room_slot_bookings_game (game_id),
  CONSTRAINT fk_room_slot_bookings_type
    FOREIGN KEY (time_slot_type_id) REFERENCES time_slot_types(id),
  CONSTRAINT fk_room_slot_bookings_room
    FOREIGN KEY (room_id) REFERENCES rooms(id),
  CONSTRAINT fk_room_slot_bookings_game
    FOREIGN KEY (game_id) REFERENCES games(id) ON DELETE CASCADE
);

CREATE TABLE weekly_payment_requests (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  week_starts_on DATE NOT NULL,
  player_id BIGINT UNSIGNED NOT NULL,
  status ENUM('draft', 'sent', 'partially_paid', 'paid', 'cancelled')
    NOT NULL DEFAULT 'draft',
  sent_at DATETIME NULL,
  due_at DATETIME NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_weekly_payment_request (week_starts_on, player_id),
  UNIQUE KEY uq_weekly_payment_request_id_player (id, player_id),
  CONSTRAINT fk_weekly_payment_requests_player
    FOREIGN KEY (player_id) REFERENCES players(id)
);

-- Stores the price and settlement state for every player/game pair.
CREATE TABLE game_charges (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  game_id BIGINT UNSIGNED NOT NULL,
  player_id BIGINT UNSIGNED NOT NULL,
  payment_request_id BIGINT UNSIGNED NULL,
  amount DECIMAL(10,2) NOT NULL,
  currency CHAR(3) NOT NULL DEFAULT 'RUB',
  settlement_method ENUM('direct', 'deposit') NOT NULL,
  status ENUM('pending', 'paid', 'waived', 'refunded') NOT NULL DEFAULT 'pending',
  paid_at DATETIME NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_game_charge (game_id, player_id),
  KEY ix_game_charges_player_status (player_id, status),
  CONSTRAINT fk_game_charges_membership
    FOREIGN KEY (game_id, player_id) REFERENCES game_players(game_id, player_id),
  CONSTRAINT fk_game_charges_request
    FOREIGN KEY (payment_request_id, player_id)
    REFERENCES weekly_payment_requests(id, player_id),
  CONSTRAINT chk_game_charges_amount CHECK (amount >= 0)
);

-- The deposit balance is SUM(amount); credits are positive and deductions negative.
CREATE TABLE deposit_transactions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  player_id BIGINT UNSIGNED NOT NULL,
  game_charge_id BIGINT UNSIGNED NULL,
  amount DECIMAL(10,2) NOT NULL,
  transaction_type ENUM('top_up', 'game_deduction', 'refund', 'adjustment') NOT NULL,
  note VARCHAR(500) NULL,
  occurred_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY ix_deposit_transactions_player_date (player_id, occurred_at),
  CONSTRAINT fk_deposit_transactions_player
    FOREIGN KEY (player_id) REFERENCES players(id),
  CONSTRAINT fk_deposit_transactions_charge
    FOREIGN KEY (game_charge_id) REFERENCES game_charges(id),
  CONSTRAINT chk_deposit_transactions_nonzero CHECK (amount <> 0)
);

INSERT INTO game_types (id, code, name) VALUES
  (1, 'one_shot', 'One-shot'),
  (2, 'module', 'Module');

INSERT INTO time_slot_types (id, code, name, starts_at, ends_at) VALUES
  (1, 'morning', 'Morning', '11:00:00', '17:00:00'),
  (2, 'evening', 'Evening', '17:00:00', '23:00:00'),
  (3, 'all_day', 'All day', '11:00:00', '23:00:00');
