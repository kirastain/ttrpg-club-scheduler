-- Deterministic integration-test fixtures. Loaded only by the mysql-test service.

INSERT INTO dms (id, name, telegram_username, preferences) VALUES
  (1, 'Alina Volkova', 'alina_rolls', 'Prefers evening slots and Room Oak.'),
  (2, 'Boris Melnikov', 'keeper_boris', 'Runs horror games for up to five players.'),
  (3, 'Maya Orlova', 'maya_gm', NULL);

INSERT INTO players (id, name, telegram_username) VALUES
  (1, 'Nikita Sokolov', 'nik_s'),
  (2, 'Elena Petrova', 'elena_dice'),
  (3, 'Pavel Morozov', 'pavel_m'),
  (4, 'Sofia Lebedeva', 'sofia_l'),
  (5, 'Ilya Popov', 'ilya_p'),
  (6, 'Anna Smirnova', 'anna_crit'),
  (7, 'Roman Kuznetsov', 'roman_k'),
  (8, 'Daria Fedorova', NULL);

INSERT INTO rooms (id, name, capacity, is_active) VALUES
  (1, 'Room Oak', 6, TRUE),
  (2, 'Room Dragon', 4, TRUE),
  (3, 'Room Lantern', 8, TRUE),
  (4, 'Old Storage Room', 3, FALSE);

INSERT INTO ttrpg_systems (id, name, edition) VALUES
  (1, 'Dungeons & Dragons', '5e'),
  (2, 'Vampire: The Masquerade', '5th Edition'),
  (3, 'Delta Green', ''),
  (4, 'Call of Cthulhu', '7th Edition'),
  (5, 'Pathfinder', '2e');

INSERT INTO game_series
  (id, title, game_type_id, dm_id, ttrpg_system_id, description, is_active)
VALUES
  (1, 'Curse of the Crimson Throne', 2, 1, 5,
   'A continuing urban fantasy module.', TRUE),
  (2, 'The Dracula Dossier', 2, 2, 3,
   'Agents investigate a conspiracy across several sessions.', TRUE);

INSERT INTO series_players (series_id, player_id, joined_at, left_at) VALUES
  (1, 1, '2026-07-01 12:00:00', NULL),
  (1, 2, '2026-07-01 12:02:00', NULL),
  (1, 3, '2026-07-01 12:04:00', NULL),
  (1, 4, '2026-07-01 12:06:00', NULL),
  (2, 5, '2026-07-03 13:00:00', NULL),
  (2, 6, '2026-07-03 13:02:00', NULL),
  (2, 7, '2026-07-03 13:04:00', NULL),
  (2, 8, '2026-07-03 13:06:00', '2026-07-20 18:00:00');

INSERT INTO games (
  id, title, game_type_id, series_id, dm_id, ttrpg_system_id,
  requested_start_at, actual_start_at, actual_end_at, requested_player_count,
  description, warnings, additional_info, status, telegram_message_id
) VALUES
  (1, 'A Wild Sheep Chase', 1, NULL, 1, 1,
   '2026-08-03 12:00:00', '2026-08-03 12:30:00', '2026-08-03 16:30:00', 5,
   'A wizard, a sheep, and a dangerous wand.', NULL,
   'New players are welcome.', 'scheduled', 'tg-1001'),
  (2, 'Last Things Last', 1, NULL, 2, 3,
   '2026-08-03 18:00:00', '2026-08-03 18:00:00', '2026-08-03 22:00:00', 4,
   'Agents must clean up after a deceased operative.',
   'Horror, body horror.', 'Bring a pencil.', 'scheduled', 'tg-1002'),
  (3, 'Crimson Throne: The Dead Warrens', 2, 1, 1, 5,
   '2026-08-05 11:00:00', '2026-08-05 11:00:00', '2026-08-05 21:30:00', 4,
   'The heroes descend beneath Korvosa.', NULL,
   'All-day session with a meal break.', 'scheduled', 'tg-1003'),
  (4, 'The Haunting', 1, NULL, 3, 4,
   '2026-08-06 17:30:00', '2026-08-06 18:00:00', '2026-08-06 22:30:00', 6,
   'Investigators explore the Corbitt house.',
   'Supernatural horror.', NULL, 'scheduled', 'tg-1004'),
  (5, 'Dracula Dossier: First Lead', 2, 2, 2, 3,
   '2026-08-08 13:00:00', '2026-08-08 13:00:00', '2026-08-08 17:00:00', 4,
   'The team follows its first lead.', 'Espionage violence.',
   NULL, 'scheduled', 'tg-1005'),
  (6, 'Beginner Dungeon', 1, NULL, 3, 1,
   '2026-08-09 12:00:00', NULL, NULL, 5,
   'Introductory adventure for first-time players.', NULL,
   'Room has not been assigned yet.', 'requested', 'tg-1006'),
  (7, 'The Last Equation', 1, NULL, 2, 3,
   '2026-07-25 18:00:00', '2026-07-25 18:00:00', '2026-07-25 22:00:00', 4,
   'A completed investigative horror game.', 'Violence.',
   NULL, 'completed', 'tg-0998'),
  (8, 'Masquerade at Midnight', 1, NULL, 3, 2,
   '2026-08-07 18:00:00', NULL, NULL, 5,
   'A cancelled social intrigue one-shot.', NULL,
   'Cancelled by the DM.', 'cancelled', 'tg-1007');

INSERT INTO game_players
  (game_id, player_id, registration_status, registered_at)
VALUES
  (1, 1, 'registered', '2026-07-26 10:00:00'),
  (1, 2, 'registered', '2026-07-26 10:05:00'),
  (1, 3, 'registered', '2026-07-26 10:10:00'),
  (1, 4, 'waitlisted', '2026-07-26 10:15:00'),
  (2, 5, 'registered', '2026-07-26 11:00:00'),
  (2, 6, 'registered', '2026-07-26 11:05:00'),
  (2, 7, 'registered', '2026-07-26 11:10:00'),
  (2, 8, 'cancelled', '2026-07-26 11:15:00'),
  (3, 1, 'registered', '2026-07-20 09:00:00'),
  (3, 2, 'registered', '2026-07-20 09:05:00'),
  (3, 3, 'registered', '2026-07-20 09:10:00'),
  (3, 4, 'registered', '2026-07-20 09:15:00'),
  (4, 3, 'registered', '2026-07-27 12:00:00'),
  (4, 4, 'registered', '2026-07-27 12:05:00'),
  (4, 5, 'registered', '2026-07-27 12:10:00'),
  (4, 6, 'registered', '2026-07-27 12:15:00'),
  (4, 7, 'registered', '2026-07-27 12:20:00'),
  (5, 5, 'registered', '2026-07-22 15:00:00'),
  (5, 6, 'registered', '2026-07-22 15:05:00'),
  (5, 7, 'registered', '2026-07-22 15:10:00'),
  (6, 1, 'registered', '2026-07-28 14:00:00'),
  (6, 8, 'registered', '2026-07-28 14:05:00'),
  (7, 2, 'attended', '2026-07-15 10:00:00'),
  (7, 5, 'attended', '2026-07-15 10:05:00'),
  (7, 6, 'no_show', '2026-07-15 10:10:00');

INSERT INTO room_slot_bookings
  (id, booking_date, time_slot_type_id, room_id, game_id)
VALUES
  (1, '2026-08-03', 1, 1, 1),
  (2, '2026-08-03', 2, 1, 2),
  (3, '2026-08-05', 3, 3, 3),
  (4, '2026-08-06', 2, 3, 4),
  (5, '2026-08-08', 1, 2, 5),
  (6, '2026-07-25', 2, 2, 7);

INSERT INTO weekly_payment_requests
  (id, week_starts_on, player_id, status, sent_at, due_at)
VALUES
  (1, '2026-08-03', 1, 'sent', '2026-07-29 10:00:00', '2026-08-02 23:00:00'),
  (2, '2026-08-03', 2, 'paid', '2026-07-29 10:01:00', '2026-08-02 23:00:00'),
  (3, '2026-08-03', 3, 'partially_paid', '2026-07-29 10:02:00', '2026-08-02 23:00:00'),
  (4, '2026-08-03', 4, 'draft', NULL, '2026-08-02 23:00:00'),
  (5, '2026-08-03', 5, 'paid', '2026-07-29 10:04:00', '2026-08-02 23:00:00'),
  (6, '2026-08-03', 6, 'sent', '2026-07-29 10:05:00', '2026-08-02 23:00:00'),
  (7, '2026-08-03', 7, 'sent', '2026-07-29 10:06:00', '2026-08-02 23:00:00');

INSERT INTO game_charges (
  id, game_id, player_id, payment_request_id, amount, currency,
  settlement_method, status, paid_at
) VALUES
  (1, 1, 1, 1, 1200.00, 'RUB', 'direct', 'pending', NULL),
  (2, 3, 1, 1, 1800.00, 'RUB', 'direct', 'pending', NULL),
  (3, 1, 2, 2, 1200.00, 'RUB', 'deposit', 'paid', '2026-07-29 10:30:00'),
  (4, 3, 2, 2, 1800.00, 'RUB', 'deposit', 'paid', '2026-07-29 10:30:00'),
  (5, 1, 3, 3, 1200.00, 'RUB', 'direct', 'paid', '2026-07-30 12:00:00'),
  (6, 3, 3, 3, 1800.00, 'RUB', 'direct', 'pending', NULL),
  (7, 4, 3, 3, 1200.00, 'RUB', 'direct', 'pending', NULL),
  (8, 3, 4, 4, 1800.00, 'RUB', 'direct', 'pending', NULL),
  (9, 4, 4, 4, 1200.00, 'RUB', 'direct', 'pending', NULL),
  (10, 2, 5, 5, 1200.00, 'RUB', 'deposit', 'paid', '2026-07-29 11:00:00'),
  (11, 4, 5, 5, 1200.00, 'RUB', 'deposit', 'paid', '2026-07-29 11:00:00'),
  (12, 5, 5, 5, 1200.00, 'RUB', 'deposit', 'paid', '2026-07-29 11:00:00'),
  (13, 2, 6, 6, 1200.00, 'RUB', 'direct', 'pending', NULL),
  (14, 4, 6, 6, 1200.00, 'RUB', 'direct', 'pending', NULL),
  (15, 5, 6, 6, 1200.00, 'RUB', 'direct', 'pending', NULL),
  (16, 2, 7, 7, 1200.00, 'RUB', 'direct', 'pending', NULL),
  (17, 4, 7, 7, 1200.00, 'RUB', 'direct', 'pending', NULL),
  (18, 5, 7, 7, 1200.00, 'RUB', 'direct', 'pending', NULL);

INSERT INTO deposit_transactions
  (id, player_id, game_charge_id, amount, transaction_type, note, occurred_at)
VALUES
  (1, 2, NULL, 5000.00, 'top_up', 'Initial deposit', '2026-07-15 14:00:00'),
  (2, 2, 3, -1200.00, 'game_deduction', 'A Wild Sheep Chase', '2026-07-29 10:30:00'),
  (3, 2, 4, -1800.00, 'game_deduction', 'The Dead Warrens', '2026-07-29 10:30:00'),
  (4, 5, NULL, 5000.00, 'top_up', 'Bank transfer', '2026-07-18 16:00:00'),
  (5, 5, 10, -1200.00, 'game_deduction', 'Last Things Last', '2026-07-29 11:00:00'),
  (6, 5, 11, -1200.00, 'game_deduction', 'The Haunting', '2026-07-29 11:00:00'),
  (7, 5, 12, -1200.00, 'game_deduction', 'Dracula Dossier', '2026-07-29 11:00:00'),
  (8, 5, NULL, 200.00, 'refund', 'Club cancellation credit', '2026-07-30 09:00:00'),
  (9, 8, NULL, 1500.00, 'top_up', 'Unused deposit fixture', '2026-07-21 13:00:00');
