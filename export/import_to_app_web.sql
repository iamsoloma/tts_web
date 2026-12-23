-- Импорт выгрузки export/*.csv в схему учебного проекта.
-- Запросы чередуются по дате создания между boom и soloma (10/9).
-- Исходные UUID сохраняются во временных таблицах для переноса связей на serial ID.
-- Выполнять один раз в app_web от имени пользователя с правом INSERT.

BEGIN;

CREATE TEMP TABLE _import_voices (
    source_id uuid PRIMARY KEY,
    owner_login text NOT NULL,
    original_filename text NOT NULL,
    audio_object_key text NOT NULL UNIQUE,
    transcript text NOT NULL,
    created_at timestamptz NOT NULL
) ON COMMIT DROP;

CREATE TEMP TABLE _import_requests (
    source_id uuid PRIMARY KEY,
    source_voice_id uuid NOT NULL,
    owner_login text NOT NULL,
    text text NOT NULL,
    reference_text text NOT NULL,
    status text NOT NULL,
    created_at timestamptz NOT NULL,
    updated_at timestamptz NOT NULL,
    finished_at timestamptz
) ON COMMIT DROP;

CREATE TEMP TABLE _import_generations (
    source_id uuid PRIMARY KEY,
    source_request_id uuid NOT NULL,
    model_name text NOT NULL,
    status text NOT NULL,
    inference_call_id text,
    audio_object_key text,
    inference_seconds double precision,
    audio_duration_seconds double precision,
    gpu_model text,
    gpu_peak_memory_allocated_bytes bigint,
    gpu_peak_memory_reserved_bytes bigint,
    error text,
    created_at timestamptz NOT NULL,
    finished_at timestamptz
) ON COMMIT DROP;

CREATE TEMP TABLE _import_ranks (
    source_request_id uuid NOT NULL,
    source_generation_id uuid NOT NULL,
    rank smallint NOT NULL,
    created_at timestamptz NOT NULL,
    PRIMARY KEY (source_request_id, source_generation_id)
) ON COMMIT DROP;

CREATE TEMP TABLE _voice_id_map (source_id uuid PRIMARY KEY, target_id integer NOT NULL) ON COMMIT DROP;
CREATE TEMP TABLE _request_id_map (source_id uuid PRIMARY KEY, target_id integer NOT NULL) ON COMMIT DROP;
CREATE TEMP TABLE _generation_id_map (source_id uuid PRIMARY KEY, target_id integer NOT NULL) ON COMMIT DROP;

DO $$
BEGIN
    IF (SELECT count(*) FROM auth.users WHERE login IN ('boom', 'soloma')) <> 2 THEN
        RAISE EXCEPTION 'Не найдены пользователи boom и soloma в auth.users';
    END IF;
END $$;

INSERT INTO _import_voices (source_id, owner_login, original_filename, audio_object_key, transcript, created_at) VALUES
    ('02971525-7c15-47a9-88d3-2437e983dd37'::uuid, 'soloma', 'RU_Male_bohon_viktor (mp3cut.net).wav', 'voices/03a34556-5e96-432f-a72c-9a6fdfdbabfe/reference.wav', 'День рождения не сегодня, но ты похоже, Санта.', '2026-12-16T12:32:43.85333Z'::timestamptz),
    ('084a018c-8817-4d7b-b217-22c235bb48d5'::uuid, 'boom', 'NEMIGA, Дорогой Дневник - Весь этот мир (mp3cut.net).wav', 'voices/994160c5-a060-49e7-9820-f5a1354d59bc/reference.wav', 'мир, выключает фонари', '2026-12-15T18:11:12.586797Z'::timestamptz),
    ('146e1d28-9457-40a7-a12d-f5c96efa57e0'::uuid, 'boom', 'Раз-два-три-четыре-пять_-вышел-зайчик-погулять.wav', 'voices/73afba22-ed96-49d0-80d7-e112619a9da5/reference.wav', 'Раз, два, три, четыре, пять, вышел зайчик погулять.', '2026-12-13T23:46:58.516095Z'::timestamptz),
    ('1b1e3a4f-bbe2-47e9-affb-7fe4265d9043'::uuid, 'soloma', '01-01--8666662905947955405.wav', 'voices/cbe25dd1-883a-4030-b1c8-2776198e7a79/reference.wav', 'Ну шо ты бродяга ебать когда выздоравливаешь-то там уже нет когда тебя ждать-то когда выпишут', '2026-12-16T07:49:05.801927Z'::timestamptz),
    ('374d706b-c9ac-425a-8129-1507ed8fd6c2'::uuid, 'boom', 'untitled.wav', 'voices/e5abe1c4-6ec5-43d5-9f89-603b014dbf05/reference.wav', 'а там же... ряды? ты можешь мне скинуть учебник, я хочу посмотреть просто типа, там же ряды задание и всякое такое', '2026-12-16T12:48:44.852211Z'::timestamptz),
    ('5548b9f5-a37e-47a2-9017-0093046f90da'::uuid, 'soloma', 'reference-recording.wav', 'voices/508e102f-d4e8-47e5-a170-f4d43c2a97b8/reference.wav', 'Добрый день.', '2026-12-16T07:36:12.16894Z'::timestamptz),
    ('57dc9422-3cd2-4c79-86cd-912fb806d438'::uuid, 'boom', 'untitled.wav', 'voices/56944d99-64c8-4088-ac77-32b06fd4bbfa/reference.wav', 'а к те а к тебе уже стартует дед мороз, а в е а в его мешке только трусики маленьких гёрлс эта эта больше чем любовь', '2026-12-16T12:36:00.660204Z'::timestamptz),
    ('63792046-a635-48e4-962f-4d6855781788'::uuid, 'soloma', 'Трамп[You are the most amazing guy].wav', 'voices/8db8538f-3e6b-44f2-8e6c-3005b2f84bf0/reference.wav', 'You are the most amazing guy', '2026-12-14T00:48:18.776686Z'::timestamptz),
    ('80644ce9-41bc-405d-87ba-486a2ebf8e46'::uuid, 'soloma', 'RU_Female_artemova_yuliya (mp3cut.net).wav', 'voices/907aa0c2-2247-4142-a98d-f5175bcf0ac5/reference.wav', 'Ты, значит, мой защитник, да?
Давай вези меня отсюда, а то солдаты меня убьют!', '2026-12-16T12:40:50.56026Z'::timestamptz),
    ('8b2637f3-7972-4be4-b3ee-212bbf385007'::uuid, 'boom', 'Раз-два-три-четыре-пять_-вышел-зайчик-погулять.wav', 'voices/53c60816-da1d-4684-93a2-4a6020ac1919/reference.wav', 'Раз, два, три, четыре, пять, вышел зайчик погулять.', '2026-12-15T06:21:59.916411Z'::timestamptz),
    ('8b2ec36a-a59a-4d7d-b023-1c3f7c177fae'::uuid, 'boom', 'reference-recording.wav', 'voices/639a4d36-6e86-42f2-be8c-8b9b7060281f/reference.wav', 'Россия Путин победа', '2026-12-16T07:39:29.821463Z'::timestamptz),
    ('98f02f86-a814-406d-a161-e4c38ce4c344'::uuid, 'soloma', 'reference-recording.wav', 'voices/c68d0823-6955-4486-b942-eac2225cffff/reference.wav', 'Сегодня холодно', '2026-12-16T07:35:18.531618Z'::timestamptz),
    ('9a62419b-c083-4437-b0f7-f583eb9d4041'::uuid, 'boom', '01-01--8666662905947955405.wav', 'voices/fd21cb2b-0e5c-4b85-af2c-b67b8eaf64ce/reference.wav', 'Ну шо ты бродяга ебать когда выздоравливаешь-то там уже нет когда тебя ждать-то когда выпишут', '2026-12-16T07:46:17.012415Z'::timestamptz),
    ('9e3986a0-3ea3-47d7-ab4d-262ad252ca5c'::uuid, 'soloma', 'reference-recording.wav', 'voices/b660c1aa-a300-40a3-a3a6-18a33591ce23/reference.wav', 'Каждый охотник желает знать, где сидит фазан.', '2026-12-15T18:01:00.57835Z'::timestamptz),
    ('b9621219-d1a1-49ec-879b-09f2fcb0c10e'::uuid, 'soloma', 'Раз-два-три-четыре-пять_-вышел-зайчик-погулять.wav', 'voices/b6380257-b69c-4077-a2e3-6438741306f0/reference.wav', 'Раз, два, три, четыре, пять, вышел зайчик погулять.', '2026-12-13T23:48:36.395388Z'::timestamptz),
    ('c52b0ab7-c0b2-4171-9ae8-844e9ef54ae6'::uuid, 'boom', 'reference-recording.wav', 'voices/d5d82aab-d075-4557-9b93-5e9a404c29ae/reference.wav', 'Фраза', '2026-12-16T07:36:09.919189Z'::timestamptz),
    ('c74625aa-0cc2-4053-9bb2-5b801f55215d'::uuid, 'boom', 'Путин[Уважаемые коллеги, добрый день. Я всех приветствую. Как правило, наше заседание приурочено ко дню прав человека].wav', 'voices/2e3c6c9b-e2ed-4acf-9034-bdf75cef7caf/reference.wav', 'Уважаемые коллеги, добрый день. Я всех приветствую. Как правило, наше заседание приурочено ко дню прав человека.', '2026-12-14T00:33:30.645348Z'::timestamptz),
    ('ca004d8f-d90f-4c08-ad3b-19402475bad8'::uuid, 'boom', 'reference-recording.wav', 'voices/f8bcf405-fefd-4b22-be6e-37bf2c88543b/reference.wav', 'Аааааээээ', '2026-12-16T07:49:18.60253Z'::timestamptz),
    ('e5e1e47e-4183-43dd-b8d7-97cc7e6f906d'::uuid, 'soloma', 'reference-recording.wav', 'voices/ca573fe9-ceaa-4c27-a0d8-770c39b8ddcd/reference.wav', 'Аааааээээ', '2026-12-16T07:44:49.007232Z'::timestamptz);

INSERT INTO _import_requests (source_id, source_voice_id, owner_login, text, reference_text, status, created_at, updated_at, finished_at) VALUES
    ('bfeac5a1-6b8b-472b-8a0d-2438fae91780'::uuid, '146e1d28-9457-40a7-a12d-f5c96efa57e0'::uuid, 'boom', 'Гражданин, покиньте опасную зону!', 'Раз, два, три, четыре, пять, вышел зайчик погулять.', 'completed', '2026-12-13T23:46:58.516095Z'::timestamptz, '2026-12-13T23:48:39.10972Z'::timestamptz, '2026-12-13T23:48:39.10972Z'::timestamptz),
    ('ecd51add-ed2b-4b3a-ad07-8a841dc1ef9e'::uuid, 'b9621219-d1a1-49ec-879b-09f2fcb0c10e'::uuid, 'soloma', 'Гражданин, покиньте опасную зону!', 'Раз, два, три, четыре, пять, вышел зайчик погулять.', 'completed', '2026-12-13T23:48:36.395388Z'::timestamptz, '2026-12-13T23:49:49.856862Z'::timestamptz, '2026-12-13T23:49:49.856862Z'::timestamptz),
    ('e97a5085-ec61-4b1a-9c56-26d8b288d85b'::uuid, 'c74625aa-0cc2-4053-9bb2-5b801f55215d'::uuid, 'boom', 'Предлагаю, выставить всем студентам группы кэ-201 5 по матанализу.', 'Уважаемые коллеги, добрый день. Я всех приветствую. Как правило, наше заседание приурочено ко дню прав человека.', 'completed', '2026-12-14T00:33:30.645348Z'::timestamptz, '2026-12-14T00:35:49.473424Z'::timestamptz, '2026-12-14T00:35:49.473424Z'::timestamptz),
    ('0bb45a10-edbe-4264-9a23-123f38c312a0'::uuid, '63792046-a635-48e4-962f-4d6855781788'::uuid, 'soloma', 'Россия — священная наша держава,
Россия — любимая наша страна.
Могучая воля, великая слава —
Твоё достоянье на все времена!', 'You are the most amazing guy', 'completed', '2026-12-14T00:48:18.776686Z'::timestamptz, '2026-12-14T00:50:42.970343Z'::timestamptz, '2026-12-14T00:50:42.970343Z'::timestamptz),
    ('522f0b9f-452e-45f1-8ff0-e9d52419945e'::uuid, '8b2637f3-7972-4be4-b3ee-212bbf385007'::uuid, 'boom', 'Сегодня ясная погода.', 'Раз, два, три, четыре, пять, вышел зайчик погулять.', 'completed', '2026-12-15T06:21:59.916411Z'::timestamptz, '2026-12-15T06:25:05.241291Z'::timestamptz, '2026-12-15T06:25:05.241291Z'::timestamptz),
    ('5e7f7a7d-3faa-4f92-910a-d29a56bc3aa5'::uuid, '9e3986a0-3ea3-47d7-ab4d-262ad252ca5c'::uuid, 'soloma', 'Мы как иллюзия обмана, фата-моргана. Весь этот мир выключает фонари. И включает их он только для нас двоих.', 'Каждый охотник желает знать, где сидит фазан.', 'completed', '2026-12-15T18:01:00.57835Z'::timestamptz, '2026-12-15T18:02:48.119534Z'::timestamptz, '2026-12-15T18:02:48.119534Z'::timestamptz),
    ('f6f07e68-a523-44ae-a394-e210bc293e6b'::uuid, '084a018c-8817-4d7b-b217-22c235bb48d5'::uuid, 'boom', 'Купи батон, по скидке, в Пятёрочке.', 'мир, выключает фонари', 'completed', '2026-12-15T18:11:12.586797Z'::timestamptz, '2026-12-15T18:13:26.408588Z'::timestamptz, '2026-12-15T18:13:26.408588Z'::timestamptz),
    ('4c8637d2-2179-4e4c-ac1e-4ca2c9859c1d'::uuid, '98f02f86-a814-406d-a161-e4c38ce4c344'::uuid, 'soloma', 'Сегодня холодно', 'Сегодня холодно', 'completed', '2026-12-16T07:35:18.531618Z'::timestamptz, '2026-12-16T07:38:08.590508Z'::timestamptz, '2026-12-16T07:38:08.590508Z'::timestamptz),
    ('068320c8-4da7-482b-b1b2-a8923273a576'::uuid, 'c52b0ab7-c0b2-4171-9ae8-844e9ef54ae6'::uuid, 'boom', 'Фраза', 'Фраза', 'completed', '2026-12-16T07:36:09.919189Z'::timestamptz, '2026-12-16T07:40:28.223162Z'::timestamptz, '2026-12-16T07:40:28.223162Z'::timestamptz),
    ('9b187587-1ae6-421b-b185-bf2ab93b60c8'::uuid, '5548b9f5-a37e-47a2-9017-0093046f90da'::uuid, 'soloma', 'Внимание, опасная зона!
Немедленно покиньте помещение.', 'Добрый день.', 'completed', '2026-12-16T07:36:12.16894Z'::timestamptz, '2026-12-16T07:40:36.296602Z'::timestamptz, '2026-12-16T07:40:36.296602Z'::timestamptz),
    ('fb35b221-9a6e-46fe-9e68-b45af18e08de'::uuid, '8b2ec36a-a59a-4d7d-b023-1c3f7c177fae'::uuid, 'boom', 'Россия Путин победа', 'Россия Путин победа', 'completed', '2026-12-16T07:39:29.821463Z'::timestamptz, '2026-12-16T07:42:06.600989Z'::timestamptz, '2026-12-16T07:42:06.600989Z'::timestamptz),
    ('11a632e5-c2ce-42e9-86ab-c1a6bc951b4b'::uuid, 'e5e1e47e-4183-43dd-b8d7-97cc7e6f906d'::uuid, 'soloma', 'Буря мглою небо кроет 
Выйду в поле ночью с конем', 'Аааааээээ', 'completed', '2026-12-16T07:44:49.007232Z'::timestamptz, '2026-12-16T07:47:47.86673Z'::timestamptz, '2026-12-16T07:47:47.86673Z'::timestamptz),
    ('857b5bb5-c4e9-4035-b068-910f9eb4b9a2'::uuid, '9a62419b-c083-4437-b0f7-f583eb9d4041'::uuid, 'boom', 'Ну шо ты бродяга ебать когда выздоравливаешь-то там уже нет когда тебя ждать-то когда выпишут', 'Ну шо ты бродяга ебать когда выздоравливаешь-то там уже нет когда тебя ждать-то когда выпишут', 'completed', '2026-12-16T07:46:17.012415Z'::timestamptz, '2026-12-16T07:48:57.554413Z'::timestamptz, '2026-12-16T07:48:57.554413Z'::timestamptz),
    ('85c6c9ce-2660-4d59-bb23-780b557ea123'::uuid, '1b1e3a4f-bbe2-47e9-affb-7fe4265d9043'::uuid, 'soloma', 'О, посмотрите на этот чизбургер с беконом, ооо, тут ещё и картошечка', 'Ну шо ты бродяга ебать когда выздоравливаешь-то там уже нет когда тебя ждать-то когда выпишут', 'completed', '2026-12-16T07:49:05.801927Z'::timestamptz, '2026-12-16T07:51:43.732093Z'::timestamptz, '2026-12-16T07:51:43.732093Z'::timestamptz),
    ('bcca0b13-61cc-44d5-9e78-ee8477569268'::uuid, 'ca004d8f-d90f-4c08-ad3b-19402475bad8'::uuid, 'boom', 'Я@ ты @ я @ ты @ я@ ты@ я@ ты@ я ты@', 'Аааааээээ', 'completed', '2026-12-16T07:49:18.60253Z'::timestamptz, '2026-12-16T07:52:02.667283Z'::timestamptz, '2026-12-16T07:52:02.667283Z'::timestamptz),
    ('a921c284-aca0-4109-9e65-090019459dee'::uuid, '02971525-7c15-47a9-88d3-2437e983dd37'::uuid, 'soloma', 'Михаил Петрович, ты зашёл в опасную зону, тебе щас бошку оторвёт!', 'День рождения не сегодня, но ты похоже, Санта.', 'completed', '2026-12-16T12:32:43.85333Z'::timestamptz, '2026-12-16T12:34:58.095705Z'::timestamptz, '2026-12-16T12:34:58.095705Z'::timestamptz),
    ('61891b59-fbcd-4842-8f8c-a762575f18f6'::uuid, '57dc9422-3cd2-4c79-86cd-912fb806d438'::uuid, 'boom', 'а к те а к тебе уже стартует дед мороз, а в е а в его мешке только трусики маленьких гёрлс эта эта больше чем любовь', 'а к те а к тебе уже стартует дед мороз, а в е а в его мешке только трусики маленьких гёрлс эта эта больше чем любовь', 'completed', '2026-12-16T12:36:00.660204Z'::timestamptz, '2026-12-16T12:38:53.524481Z'::timestamptz, '2026-12-16T12:38:53.524481Z'::timestamptz),
    ('daf3eb02-b932-4faf-8ae4-a3e6f986e900'::uuid, '80644ce9-41bc-405d-87ba-486a2ebf8e46'::uuid, 'soloma', 'Бляяяяя, ты маслину поймаешь!', 'Ты, значит, мой защитник, да?
Давай вези меня отсюда, а то солдаты меня убьют!', 'completed', '2026-12-16T12:40:50.56026Z'::timestamptz, '2026-12-16T12:42:53.348389Z'::timestamptz, '2026-12-16T12:42:53.348389Z'::timestamptz),
    ('66977215-e234-4b7c-9074-993d49841b1d'::uuid, '374d706b-c9ac-425a-8129-1507ed8fd6c2'::uuid, 'boom', 'а там же... ряды? ты можешь мне скинуть учебник, я хочу посмотреть просто типа, там же ряды задание и всякое такое', 'а там же... ряды? ты можешь мне скинуть учебник, я хочу посмотреть просто типа, там же ряды задание и всякое такое', 'completed', '2026-12-16T12:48:44.852211Z'::timestamptz, '2026-12-16T12:51:11.521519Z'::timestamptz, '2026-12-16T12:51:11.521519Z'::timestamptz);

INSERT INTO _import_generations (source_id, source_request_id, model_name, status, inference_call_id, audio_object_key, inference_seconds, audio_duration_seconds, gpu_model, gpu_peak_memory_allocated_bytes, gpu_peak_memory_reserved_bytes, error, created_at, finished_at) VALUES
    ('03372b4d-5e9f-4707-9882-b295998ab7d5'::uuid, 'bfeac5a1-6b8b-472b-8a0d-2438fae91780'::uuid, 'omnivoice', 'completed', 'fc-01M9RWV172YMZ2RJ9N5HM1GXM6', 'generations/03372b4d-5e9f-4707-9882-b295998ab7d5.wav', '3.310375', '4.15', 'NVIDIA A10', '2213960192', '2424307712', NULL, '2026-12-13T23:46:58.516095Z'::timestamptz, '2026-12-13T23:47:23.505348Z'::timestamptz),
    ('06857923-e9e1-485c-a12c-c67a2c0a4efe'::uuid, 'e97a5085-ec61-4b1a-9c56-26d8b288d85b'::uuid, 'omnivoice', 'completed', 'fc-01M9RZG94A8D9TQCKFY4J6EGY2', 'generations/06857923-e9e1-485c-a12c-c67a2c0a4efe.wav', '6.172219', '6.68', 'NVIDIA L4', '2320759808', '2365587456', NULL, '2026-12-14T00:33:30.645348Z'::timestamptz, '2026-12-14T00:34:03.85949Z'::timestamptz),
    ('08187da4-9a98-410a-9242-20b04b46c50b'::uuid, '4c8637d2-2179-4e4c-ac1e-4ca2c9859c1d'::uuid, 'omnivoice', 'completed', 'fc-01M9YWE06RCJCHDMHXTESRWA7K', 'generations/08187da4-9a98-410a-9242-20b04b46c50b.wav', '6.433976', '2.68', 'Tesla T4', '2114421760', '2252341248', NULL, '2026-12-16T07:35:18.531618Z'::timestamptz, '2026-12-16T07:35:58.787993Z'::timestamptz),
    ('0dbbf6c8-63db-4171-8a9a-16c879dfa6f7'::uuid, 'f6f07e68-a523-44ae-a394-e210bc293e6b'::uuid, 'zonos3-mini', 'completed', 'fc-01M9XEDMREM81DAGS9PHRS7NQH', 'generations/0dbbf6c8-63db-4171-8a9a-16c879dfa6f7.wav', '2.944231', '1', 'NVIDIA A10G', '2628578816', '2699034624', NULL, '2026-12-15T18:11:12.586797Z'::timestamptz, '2026-12-15T18:11:36.404514Z'::timestamptz),
    ('0e58be0c-49e2-4f59-bf16-096d6751bcb7'::uuid, '61891b59-fbcd-4842-8f8c-a762575f18f6'::uuid, 'voxcpm2', 'completed', 'fc-01M9ZDMGDV6EY7CHAJN7609JEV', 'generations/0e58be0c-49e2-4f59-bf16-096d6751bcb7.wav', '19.245818', '8.16', 'Tesla T4', '6061694976', '6681526272', NULL, '2026-12-16T12:36:00.660204Z'::timestamptz, '2026-12-16T12:38:53.518971Z'::timestamptz),
    ('11a892cf-fb8a-407f-996e-203574e0cb0b'::uuid, '522f0b9f-452e-45f1-8ff0-e9d52419945e'::uuid, 'zonos3-mini', 'completed', 'fc-01M9W5V0JM7W381ETHHHZGT7HD', 'generations/11a892cf-fb8a-407f-996e-203574e0cb0b.wav', '5.49098', '2.8', 'Tesla T4', '2651792896', '2720006144', NULL, '2026-12-15T06:21:59.916411Z'::timestamptz, '2026-12-15T06:22:44.643286Z'::timestamptz),
    ('16687e54-e3af-4d03-9ade-11f26ab56402'::uuid, '61891b59-fbcd-4842-8f8c-a762575f18f6'::uuid, 'omnivoice', 'completed', 'fc-01M9ZDMGASR4HPCP0Q409ZVYDA', 'generations/16687e54-e3af-4d03-9ade-11f26ab56402.wav', '3.84129', '12.89', 'NVIDIA A10', '2457363968', '2602565632', NULL, '2026-12-16T12:36:00.660204Z'::timestamptz, '2026-12-16T12:36:21.306656Z'::timestamptz),
    ('16e364dc-39f8-4afd-abe2-403ca84aa847'::uuid, 'a921c284-aca0-4109-9e65-090019459dee'::uuid, 'audio8', 'completed', 'fc-01M9ZDEHPPY3PFM9KZF5T2V68D', 'generations/16e364dc-39f8-4afd-abe2-403ca84aa847.wav', '18.525784', '6.315828', 'Tesla T4', '2568812032', '2956984320', NULL, '2026-12-16T12:32:43.85333Z'::timestamptz, '2026-12-16T12:33:22.126069Z'::timestamptz),
    ('1b46a195-a154-4c88-95ee-905cf41bbc8c'::uuid, '66977215-e234-4b7c-9074-993d49841b1d'::uuid, 'omnivoice', 'completed', 'fc-01M9ZEBXR2662Q2NHWWWT5FBF0', 'generations/1b46a195-a154-4c88-95ee-905cf41bbc8c.wav', '6.336621', '6.88', 'NVIDIA L4', '2241349632', '2357198848', NULL, '2026-12-16T12:48:44.852211Z'::timestamptz, '2026-12-16T12:49:17.719676Z'::timestamptz),
    ('1c7b8b7c-bddd-42c1-bf01-2203c10d5c54'::uuid, '85c6c9ce-2660-4d59-bb23-780b557ea123'::uuid, 'zonos3-mini', 'completed', 'fc-01M9YX74601V5DH5NN1JYRJF53', 'generations/1c7b8b7c-bddd-42c1-bf01-2203c10d5c54.wav', '7.687671', '6.533333', 'Tesla T4', '2701836288', '2799697920', NULL, '2026-12-16T07:49:05.801927Z'::timestamptz, '2026-12-16T07:49:45.830132Z'::timestamptz),
    ('1d2f2a7f-43fc-4b75-ab5f-77cb6c454366'::uuid, 'fb35b221-9a6e-46fe-9e68-b45af18e08de'::uuid, 'zonos3-mini', 'completed', 'fc-01M9YWNHTSFW67KGTQGAHZR7EG', 'generations/1d2f2a7f-43fc-4b75-ab5f-77cb6c454366.wav', '4.877741', '2.666667', 'NVIDIA L4', '2648916992', '2724200448', NULL, '2026-12-16T07:39:29.821463Z'::timestamptz, '2026-12-16T07:39:54.418866Z'::timestamptz),
    ('1d92fc06-961e-4ef6-8811-ed7f7ca0e035'::uuid, '11a632e5-c2ce-42e9-86ab-c1a6bc951b4b'::uuid, 'audio8', 'completed', 'fc-01M9YWZCA4XEXS2E4G4X1DXT3V', 'generations/1d92fc06-961e-4ef6-8811-ed7f7ca0e035.wav', '17.823039', '4.829751', 'NVIDIA L4', '2205473792', '2411724800', NULL, '2026-12-16T07:44:49.007232Z'::timestamptz, '2026-12-16T07:45:30.083306Z'::timestamptz),
    ('223baf05-3473-48dd-b70a-493a3899586c'::uuid, '0bb45a10-edbe-4264-9a23-123f38c312a0'::uuid, 'voxcpm2', 'completed', 'fc-01M9S0BAMGZP9J33GFWA0PHEYX', 'generations/223baf05-3473-48dd-b70a-493a3899586c.wav', '21.099659', '8.96', 'Tesla T4', '5962554880', '6228541440', NULL, '2026-12-14T00:48:18.776686Z'::timestamptz, '2026-12-14T00:50:42.968782Z'::timestamptz),
    ('245a7620-dc84-4f6c-868f-e244736fed08'::uuid, '522f0b9f-452e-45f1-8ff0-e9d52419945e'::uuid, 'audio8', 'completed', 'fc-01M9W5V0KC3VKHFH4P0F7M9GWY', 'generations/245a7620-dc84-4f6c-868f-e244736fed08.wav', '11.334823', '1.996916', 'Tesla T4', '2328991232', '2629828608', NULL, '2026-12-15T06:21:59.916411Z'::timestamptz, '2026-12-15T06:22:52.801525Z'::timestamptz),
    ('266e4574-4656-47e5-85fe-aef25a129839'::uuid, '85c6c9ce-2660-4d59-bb23-780b557ea123'::uuid, 'voxtream3', 'completed', 'fc-01M9YX745S8GCZAGAK1JB4MKYE', 'generations/266e4574-4656-47e5-85fe-aef25a129839.wav', '28.771814', '6.24', 'NVIDIA L4', '1855869440', '2459959296', NULL, '2026-12-16T07:49:05.801927Z'::timestamptz, '2026-12-16T07:50:19.670115Z'::timestamptz),
    ('27d6b6f7-3980-41b0-a6a3-e869258e8e60'::uuid, '61891b59-fbcd-4842-8f8c-a762575f18f6'::uuid, 'audio8', 'completed', 'fc-01M9ZDMFYPV1V14BDA8T9SMJEZ', 'generations/27d6b6f7-3980-41b0-a6a3-e869258e8e60.wav', '53.581344', '35.108571', 'NVIDIA A10', '4005723136', '5559549952', NULL, '2026-12-16T12:36:00.660204Z'::timestamptz, '2026-12-16T12:37:11.050257Z'::timestamptz),
    ('2d16e5ae-7e7c-4d2b-bd71-6dea42910464'::uuid, '11a632e5-c2ce-42e9-86ab-c1a6bc951b4b'::uuid, 'omnivoice', 'completed', 'fc-01M9YWZCBDMKQP4NXNDXFBJ31D', 'generations/2d16e5ae-7e7c-4d2b-bd71-6dea42910464.wav', '6.057795', '11.11', 'NVIDIA L4', '2252660224', '2514485248', NULL, '2026-12-16T07:44:49.007232Z'::timestamptz, '2026-12-16T07:45:18.719671Z'::timestamptz),
    ('2d9275a2-ba3f-4f9d-be8f-a3edbf62d075'::uuid, 'f6f07e68-a523-44ae-a394-e210bc293e6b'::uuid, 'omnivoice', 'completed', 'fc-01M9XEDMMH8J738JD1CA2SV158', 'generations/2d9275a2-ba3f-4f9d-be8f-a3edbf62d075.wav', '5.825673', '3.24', 'Tesla T4', '2095130112', '2235564032', NULL, '2026-12-15T18:11:12.586797Z'::timestamptz, '2026-12-15T18:11:50.216553Z'::timestamptz),
    ('303e0f27-53bc-440a-9c26-b4edcce2d1d9'::uuid, '068320c8-4da7-482b-b1b2-a8923273a576'::uuid, 'voxtream3', 'completed', 'fc-01M9YWFEWY4RPQFPJTCJ8QAM55', 'generations/303e0f27-53bc-440a-9c26-b4edcce2d1d9.wav', '1.412333', '0.8', 'Tesla T4', '1832240128', '2019557376', NULL, '2026-12-16T07:36:09.919189Z'::timestamptz, '2026-12-16T07:36:14.608511Z'::timestamptz),
    ('318f03f2-dfbd-49aa-b7aa-9e1165fd8209'::uuid, '4c8637d2-2179-4e4c-ac1e-4ca2c9859c1d'::uuid, 'voxcpm2', 'completed', 'fc-01M9YWE09X6506J9VD899YDYK8', 'generations/318f03f2-dfbd-49aa-b7aa-9e1165fd8209.wav', '4.044077', '1.12', 'Tesla T4', '5907297280', '6109003776', NULL, '2026-12-16T07:35:18.531618Z'::timestamptz, '2026-12-16T07:38:08.588621Z'::timestamptz),
    ('31961eb8-4e96-4606-bf26-e4c95999b326'::uuid, '5e7f7a7d-3faa-4f92-910a-d29a56bc3aa5'::uuid, 'voxtream3', 'completed', 'fc-01M9XDV1STBVGJ2XEH50KZT8ED', 'generations/31961eb8-4e96-4606-bf26-e4c95999b326.wav', '21.391376', '7.76', 'NVIDIA A10', '1803892736', '2311061504', NULL, '2026-12-15T18:01:00.57835Z'::timestamptz, '2026-12-15T18:02:09.600206Z'::timestamptz),
    ('3d1d7b9a-2b23-42cf-9744-4cfef4a3bb4f'::uuid, 'daf3eb02-b932-4faf-8ae4-a3e6f986e900'::uuid, 'voxtream3', 'completed', 'fc-01M9ZDXDJY45CWS6S2CSF964MY', 'generations/3d1d7b9a-2b23-42cf-9744-4cfef4a3bb4f.wav', '26.378101', '3.04', 'Tesla T4', '1805663232', '2353004544', NULL, '2026-12-16T12:40:50.56026Z'::timestamptz, '2026-12-16T12:42:05.215987Z'::timestamptz),
    ('3f6ef47c-c49e-4364-b957-9e64fd146fa3'::uuid, '9b187587-1ae6-421b-b185-bf2ab93b60c8'::uuid, 'voxcpm2', 'completed', 'fc-01M9YWFGTVBZTC863D2PK0J473', 'generations/3f6ef47c-c49e-4364-b957-9e64fd146fa3.wav', '4.61533', '3.68', 'NVIDIA L4', '5946173440', '6928990208', NULL, '2026-12-16T07:36:12.16894Z'::timestamptz, '2026-12-16T07:40:36.288525Z'::timestamptz),
    ('403d008c-b272-4d01-97fd-90de68d8e3f8'::uuid, '0bb45a10-edbe-4264-9a23-123f38c312a0'::uuid, 'zonos3-mini', 'completed', 'fc-01M9S0BAGJX78S3WRPJ4F8VYC6', 'generations/403d008c-b272-4d01-97fd-90de68d8e3f8.wav', '3.803075', '2.133333', 'Tesla T4', '2652580352', '2717908992', NULL, '2026-12-14T00:48:18.776686Z'::timestamptz, '2026-12-14T00:48:44.729876Z'::timestamptz),
    ('41c86607-50e4-453f-9893-5ca92d398ca0'::uuid, '85c6c9ce-2660-4d59-bb23-780b557ea123'::uuid, 'voxcpm2', 'completed', 'fc-01M9YX742V6C3ZRH9JYC96ZAYS', 'generations/41c86607-50e4-453f-9893-5ca92d398ca0.wav', '11.811755', '4.64', 'Tesla T4', '5912789504', '6513754112', NULL, '2026-12-16T07:49:05.801927Z'::timestamptz, '2026-12-16T07:51:43.730555Z'::timestamptz),
    ('441134b9-cd37-457b-b530-79cc8380878f'::uuid, '61891b59-fbcd-4842-8f8c-a762575f18f6'::uuid, 'zonos3-mini', 'completed', 'fc-01M9ZDMG8R0K0BP1VSN9FF0YKD', 'generations/441134b9-cd37-457b-b530-79cc8380878f.wav', '6.457666', '12.866667', 'NVIDIA A10', '2781246464', '2894069760', NULL, '2026-12-16T12:36:00.660204Z'::timestamptz, '2026-12-16T12:36:23.064168Z'::timestamptz),
    ('44cfbe23-f88b-400f-926c-7a76d1aac5d9'::uuid, 'ecd51add-ed2b-4b3a-ad07-8a841dc1ef9e'::uuid, 'zonos3-mini', 'completed', 'fc-01M9RWXXD7Q7H3FP2GBFVZRFYP', 'generations/44cfbe23-f88b-400f-926c-7a76d1aac5d9.wav', '3.537033', '3.333333', 'NVIDIA A10', '2657659392', '2734686208', NULL, '2026-12-13T23:48:36.395388Z'::timestamptz, '2026-12-13T23:49:49.852122Z'::timestamptz),
    ('45070218-3b8a-4bfc-8364-d351dbe9346f'::uuid, '5e7f7a7d-3faa-4f92-910a-d29a56bc3aa5'::uuid, 'audio8', 'completed', 'fc-01M9XDV1M6146PW3YY8FVSXDWC', 'generations/45070218-3b8a-4bfc-8364-d351dbe9346f.wav', '26.831951', '11.052698', 'Tesla T4', '3050053632', '3581935616', NULL, '2026-12-15T18:01:00.57835Z'::timestamptz, '2026-12-15T18:02:08.308128Z'::timestamptz),
    ('4672a10e-0496-4b3b-a5ab-85218b8bc066'::uuid, '5e7f7a7d-3faa-4f92-910a-d29a56bc3aa5'::uuid, 'voxcpm2', 'completed', 'fc-01M9XDV1KEC0NETEVSP6HS6JDK', 'generations/4672a10e-0496-4b3b-a5ab-85218b8bc066.wav', '5.795541', '7.2', 'NVIDIA A10', '5910539776', '6882852864', NULL, '2026-12-15T18:01:00.57835Z'::timestamptz, '2026-12-15T18:02:48.112567Z'::timestamptz),
    ('4995d166-1aec-4e2e-b269-feac27270482'::uuid, 'ecd51add-ed2b-4b3a-ad07-8a841dc1ef9e'::uuid, 'audio8', 'completed', 'fc-01M9RWXXEH8VZ40YVNAMNXAEBR', 'generations/4995d166-1aec-4e2e-b269-feac27270482.wav', '12.738422', '3.854512', 'Tesla T4', '2328991232', '2629828608', NULL, '2026-12-13T23:48:36.395388Z'::timestamptz, '2026-12-13T23:49:07.858612Z'::timestamptz),
    ('4aa7fa8d-5f4a-45ca-821b-65c3c3cea270'::uuid, 'a921c284-aca0-4109-9e65-090019459dee'::uuid, 'voxtream3', 'completed', 'fc-01M9ZDEHPYPMEMT0S7R53JTDWY', 'generations/4aa7fa8d-5f4a-45ca-821b-65c3c3cea270.wav', '27.272092', '4.8', 'Tesla T4', '1784986624', '2311061504', NULL, '2026-12-16T12:32:43.85333Z'::timestamptz, '2026-12-16T12:33:57.908929Z'::timestamptz),
    ('4d1c2b79-9a32-4b99-8dbf-f72c8431149d'::uuid, '66977215-e234-4b7c-9074-993d49841b1d'::uuid, 'audio8', 'completed', 'fc-01M9ZEBXR98E6ZCXP1AYD39XJ5', 'generations/4d1c2b79-9a32-4b99-8dbf-f72c8431149d.wav', '22.354377', '6.687347', 'NVIDIA L4', '2314941440', '2663383040', NULL, '2026-12-16T12:48:44.852211Z'::timestamptz, '2026-12-16T12:49:35.905924Z'::timestamptz),
    ('4dd31709-6db6-4be5-817e-5404fd6bc6b9'::uuid, 'a921c284-aca0-4109-9e65-090019459dee'::uuid, 'voxcpm2', 'completed', 'fc-01M9ZDEHPT1NMR3CCHMFR2M7HE', 'generations/4dd31709-6db6-4be5-817e-5404fd6bc6b9.wav', '11.662905', '4.96', 'Tesla T4', '5909974016', '6243221504', NULL, '2026-12-16T12:32:43.85333Z'::timestamptz, '2026-12-16T12:34:58.089731Z'::timestamptz),
    ('4e52cd63-efa4-42da-bcc1-f5e59219c903'::uuid, 'daf3eb02-b932-4faf-8ae4-a3e6f986e900'::uuid, 'voxcpm2', 'completed', 'fc-01M9ZDXDJYEV50HZCECHTWQ9YM', 'generations/4e52cd63-efa4-42da-bcc1-f5e59219c903.wav', '5.073556', '1.92', 'Tesla T4', '5908910592', '6257901568', NULL, '2026-12-16T12:40:50.56026Z'::timestamptz, '2026-12-16T12:42:53.346425Z'::timestamptz),
    ('4f2bf1e5-bb01-48e8-bf34-33a5ce14b7c0'::uuid, '068320c8-4da7-482b-b1b2-a8923273a576'::uuid, 'omnivoice', 'completed', 'fc-01M9YWFEFHZ5289KYDQHSXVT88', 'generations/4f2bf1e5-bb01-48e8-bf34-33a5ce14b7c0.wav', '2.005796', '3.24', 'Tesla T4', '2174106112', '2415919104', NULL, '2026-12-16T07:36:09.919189Z'::timestamptz, '2026-12-16T07:36:18.150568Z'::timestamptz),
    ('5205ac6c-f31e-456c-a611-058b35c71758'::uuid, '66977215-e234-4b7c-9074-993d49841b1d'::uuid, 'zonos3-mini', 'completed', 'fc-01M9ZEBXPH210FR8S8A624M2PQ', 'generations/5205ac6c-f31e-456c-a611-058b35c71758.wav', '6.904878', '9.133333', 'Tesla T4', '2734221312', '2847932416', NULL, '2026-12-16T12:48:44.852211Z'::timestamptz, '2026-12-16T12:49:17.058292Z'::timestamptz),
    ('52a9c689-3ca3-4771-bbfc-ddefddf03a97'::uuid, '0bb45a10-edbe-4264-9a23-123f38c312a0'::uuid, 'audio8', 'completed', 'fc-01M9S0BAH2RBCJHPA4YQFYCG1D', 'generations/52a9c689-3ca3-4771-bbfc-ddefddf03a97.wav', '30.410139', '12.027937', 'Tesla T4', '3150541824', '3468689408', NULL, '2026-12-14T00:48:18.776686Z'::timestamptz, '2026-12-14T00:49:12.668072Z'::timestamptz),
    ('535feac7-9d5b-49d5-8710-705932655fb8'::uuid, 'e97a5085-ec61-4b1a-9c56-26d8b288d85b'::uuid, 'voxcpm2', 'completed', 'fc-01M9RZG8YYFDWY90MRWHD2CJ8N', 'generations/535feac7-9d5b-49d5-8710-705932655fb8.wav', '13.122111', '5.28', 'Tesla T4', '5912667648', '6532628480', NULL, '2026-12-14T00:33:30.645348Z'::timestamptz, '2026-12-14T00:35:49.470611Z'::timestamptz),
    ('551bcd79-f4b7-40b1-aeff-299201b53356'::uuid, '4c8637d2-2179-4e4c-ac1e-4ca2c9859c1d'::uuid, 'audio8', 'completed', 'fc-01M9YWE0H9NJ37B1504FC8YC0A', 'generations/551bcd79-f4b7-40b1-aeff-299201b53356.wav', '10.48544', '1.671837', 'Tesla T4', '2098561024', '2193620992', NULL, '2026-12-16T07:35:18.531618Z'::timestamptz, '2026-12-16T07:36:01.123062Z'::timestamptz),
    ('5730dd66-78e1-48ef-9254-ad5c3a47a63d'::uuid, 'f6f07e68-a523-44ae-a394-e210bc293e6b'::uuid, 'voxtream3', 'completed', 'fc-01M9XEDMNEZM0F71GJ1WXJ25R5', 'generations/5730dd66-78e1-48ef-9254-ad5c3a47a63d.wav', '30.102916', '3.84', 'Tesla T4', '1781496320', '2311061504', NULL, '2026-12-15T18:11:12.586797Z'::timestamptz, '2026-12-15T18:12:20.238966Z'::timestamptz),
    ('5a0dd849-5d2d-4bc7-bc70-18a23cc9f8fb'::uuid, '857b5bb5-c4e9-4035-b068-910f9eb4b9a2'::uuid, 'zonos3-mini', 'completed', 'fc-01M9YX1ZEBDMTA6TNSM4634THG', 'generations/5a0dd849-5d2d-4bc7-bc70-18a23cc9f8fb.wav', '8.086646', '8.666667', 'NVIDIA L4', '2732027904', '2816475136', NULL, '2026-12-16T07:46:17.012415Z'::timestamptz, '2026-12-16T07:46:44.852107Z'::timestamptz),
    ('5bbe5475-dcd0-420c-8fe8-c327be287934'::uuid, '522f0b9f-452e-45f1-8ff0-e9d52419945e'::uuid, 'omnivoice', 'completed', 'fc-01M9W5V0ZX1C5HK9054CS6ZB3C', 'generations/5bbe5475-dcd0-420c-8fe8-c327be287934.wav', '7.312263', '2.8', 'NVIDIA L4', '2213960192', '2371878912', NULL, '2026-12-15T06:21:59.916411Z'::timestamptz, '2026-12-15T06:22:33.05428Z'::timestamptz),
    ('683c9260-7eda-4311-84f0-ab197d471f7c'::uuid, '857b5bb5-c4e9-4035-b068-910f9eb4b9a2'::uuid, 'voxtream3', 'completed', 'fc-01M9YX1YYBBDA2XCKWBSPXHF5Q', 'generations/683c9260-7eda-4311-84f0-ab197d471f7c.wav', '2.597942', '8.72', 'NVIDIA L4', '1880808960', '2229272576', NULL, '2026-12-16T07:46:17.012415Z'::timestamptz, '2026-12-16T07:46:22.517167Z'::timestamptz),
    ('6e5acdbf-9815-4561-88c3-05f9aa7a25c0'::uuid, 'daf3eb02-b932-4faf-8ae4-a3e6f986e900'::uuid, 'omnivoice', 'completed', 'fc-01M9ZDXDJPSBEMGPC60KSE39BR', 'generations/6e5acdbf-9815-4561-88c3-05f9aa7a25c0.wav', '4.681171', '2.12', 'Tesla T4', '2178912768', '2363490304', NULL, '2026-12-16T12:40:50.56026Z'::timestamptz, '2026-12-16T12:41:17.263559Z'::timestamptz),
    ('70f3f36f-6265-4ae4-9958-f5d1a7e55fb2'::uuid, 'fb35b221-9a6e-46fe-9e68-b45af18e08de'::uuid, 'audio8', 'completed', 'fc-01M9YWNHX9AWNG76TZ1HWX1ATM', 'generations/70f3f36f-6265-4ae4-9958-f5d1a7e55fb2.wav', '13.737787', '2.693515', 'NVIDIA L4', '2076290048', '2285895680', NULL, '2026-12-16T07:39:29.821463Z'::timestamptz, '2026-12-16T07:40:03.967142Z'::timestamptz),
    ('7404999a-08e7-49ef-970f-9dd761c2d3d4'::uuid, 'fb35b221-9a6e-46fe-9e68-b45af18e08de'::uuid, 'omnivoice', 'completed', 'fc-01M9YWNHRPZKPYQF96E3JJ3ECX', 'generations/7404999a-08e7-49ef-970f-9dd761c2d3d4.wav', '6.225532', '1.9', 'NVIDIA L4', '2125984768', '2254438400', NULL, '2026-12-16T07:39:29.821463Z'::timestamptz, '2026-12-16T07:39:58.247299Z'::timestamptz),
    ('7b06a288-66f7-45be-82ab-8d3edeea0288'::uuid, 'fb35b221-9a6e-46fe-9e68-b45af18e08de'::uuid, 'voxtream3', 'completed', 'fc-01M9YWNHYEVHCA33VDAMRPBVE5', 'generations/7b06a288-66f7-45be-82ab-8d3edeea0288.wav', '20.759585', '1.92', 'Tesla T4', '1785572864', '2311061504', NULL, '2026-12-16T07:39:29.821463Z'::timestamptz, '2026-12-16T07:40:26.151152Z'::timestamptz),
    ('7be37ef7-b9a0-4640-819b-48804213c08e'::uuid, 'bcca0b13-61cc-44d5-9e78-ee8477569268'::uuid, 'voxtream3', 'completed', 'fc-01M9YX7G75770S9W9EEVHPPJDP', 'generations/7be37ef7-b9a0-4640-819b-48804213c08e.wav', '27.422352', '2.4', 'NVIDIA L4', '1781205504', '2363490304', NULL, '2026-12-16T07:49:18.60253Z'::timestamptz, '2026-12-16T07:50:22.085908Z'::timestamptz),
    ('7c1455bf-01f7-4eab-9c0c-4e9b441cd574'::uuid, '9b187587-1ae6-421b-b185-bf2ab93b60c8'::uuid, 'audio8', 'completed', 'fc-01M9YWFGZ4BM3JCRA20GZ72JA7', 'generations/7c1455bf-01f7-4eab-9c0c-4e9b441cd574.wav', '17.386663', '6.548027', 'Tesla T4', '2661129728', '3028287488', NULL, '2026-12-16T07:36:12.16894Z'::timestamptz, '2026-12-16T07:36:40.392609Z'::timestamptz),
    ('7c3c246e-9b9d-4101-904d-481fd2925b00'::uuid, 'daf3eb02-b932-4faf-8ae4-a3e6f986e900'::uuid, 'audio8', 'completed', 'fc-01M9ZDXDRXSNAXE4X8CC9T26XG', 'generations/7c3c246e-9b9d-4101-904d-481fd2925b00.wav', '12.107767', '3.157914', 'Tesla T4', '2246307840', '2501902336', NULL, '2026-12-16T12:40:50.56026Z'::timestamptz, '2026-12-16T12:41:23.472842Z'::timestamptz),
    ('7d022528-dae7-4dab-b600-6819d194149e'::uuid, '85c6c9ce-2660-4d59-bb23-780b557ea123'::uuid, 'audio8', 'completed', 'fc-01M9YX7473SPBHQPEGXS5F8FSR', 'generations/7d022528-dae7-4dab-b600-6819d194149e.wav', '18.913607', '7.012426', 'Tesla T4', '2638244864', '3388997632', NULL, '2026-12-16T07:49:05.801927Z'::timestamptz, '2026-12-16T07:49:49.60243Z'::timestamptz),
    ('81336579-3c24-403f-8591-188667123cd0'::uuid, 'bcca0b13-61cc-44d5-9e78-ee8477569268'::uuid, 'omnivoice', 'completed', 'fc-01M9YX7G9CERA2ZVJH6M1CT1X0', 'generations/81336579-3c24-403f-8591-188667123cd0.wav', '4.885322', '6.82', 'Tesla T4', '2148149248', '2264924160', NULL, '2026-12-16T07:49:18.60253Z'::timestamptz, '2026-12-16T07:49:42.140076Z'::timestamptz),
    ('814faa2a-b166-4984-8cf5-b4e07261cebf'::uuid, '11a632e5-c2ce-42e9-86ab-c1a6bc951b4b'::uuid, 'voxtream3', 'completed', 'fc-01M9YWZC9E8XRVF46N7E7BB1AF', 'generations/814faa2a-b166-4984-8cf5-b4e07261cebf.wav', '29.986912', '5.28', 'NVIDIA L4', '1782519808', '2363490304', NULL, '2026-12-16T07:44:49.007232Z'::timestamptz, '2026-12-16T07:45:59.805696Z'::timestamptz),
    ('826b4a6a-6be1-4dca-b5dd-573597c3cfee'::uuid, '857b5bb5-c4e9-4035-b068-910f9eb4b9a2'::uuid, 'omnivoice', 'completed', 'fc-01M9YX1ZGK7RQ1AZF4XCGC73E0', 'generations/826b4a6a-6be1-4dca-b5dd-573597c3cfee.wav', '5.777191', '9.68', 'Tesla T4', '2328096256', '2447376384', NULL, '2026-12-16T07:46:17.012415Z'::timestamptz, '2026-12-16T07:46:41.258023Z'::timestamptz),
    ('89b42654-ab47-4551-a7cc-a9b34788b942'::uuid, '5e7f7a7d-3faa-4f92-910a-d29a56bc3aa5'::uuid, 'zonos3-mini', 'completed', 'fc-01M9XDV1NVGH8XCKCYV36N9E3Q', 'generations/89b42654-ab47-4551-a7cc-a9b34788b942.wav', '4.842811', '7.333333', 'NVIDIA A10', '2713367040', '2803892224', NULL, '2026-12-15T18:01:00.57835Z'::timestamptz, '2026-12-15T18:01:30.466819Z'::timestamptz),
    ('8d6d981a-0dcb-421f-a82d-7ffb3d88802a'::uuid, 'bfeac5a1-6b8b-472b-8a0d-2438fae91780'::uuid, 'voxcpm2', 'completed', 'fc-01M9RWV17VRG5YRJVPRV82YYH4', 'generations/8d6d981a-0dcb-421f-a82d-7ffb3d88802a.wav', '2.501035', '2.56', 'NVIDIA A10', '5822986752', '6759120896', NULL, '2026-12-13T23:46:58.516095Z'::timestamptz, '2026-12-13T23:48:39.103768Z'::timestamptz),
    ('9fc0c86e-68b2-4c7f-b679-df2b2dfe10df'::uuid, 'e97a5085-ec61-4b1a-9c56-26d8b288d85b'::uuid, 'zonos3-mini', 'completed', 'fc-01M9RZG91E8JBN42WMPRAH0FAW', 'generations/9fc0c86e-68b2-4c7f-b679-df2b2dfe10df.wav', '7.441008', '7.4', 'NVIDIA L4', '2714095104', '2808086528', NULL, '2026-12-14T00:33:30.645348Z'::timestamptz, '2026-12-14T00:34:04.039137Z'::timestamptz),
    ('a0015425-d201-445d-8f59-9e314c5ff3cd'::uuid, '068320c8-4da7-482b-b1b2-a8923273a576'::uuid, 'zonos3-mini', 'completed', 'fc-01M9YWFEH6W3MXPJQRFRKG60QM', 'generations/a0015425-d201-445d-8f59-9e314c5ff3cd.wav', '3.319526', '1.533333', 'Tesla T4', '2641461248', '2705326080', NULL, '2026-12-16T07:36:09.919189Z'::timestamptz, '2026-12-16T07:37:25.994055Z'::timestamptz),
    ('a093d0b2-23c9-464a-bf1a-3df8daec9663'::uuid, '11a632e5-c2ce-42e9-86ab-c1a6bc951b4b'::uuid, 'voxcpm2', 'completed', 'fc-01M9YWZCA5JZR054AMK3KARK6H', 'generations/a093d0b2-23c9-464a-bf1a-3df8daec9663.wav', '10.791839', '3.36', 'Tesla T4', '5908791296', '6171918336', NULL, '2026-12-16T07:44:49.007232Z'::timestamptz, '2026-12-16T07:47:47.859548Z'::timestamptz),
    ('a186d9a6-e45e-429d-be3d-7b757b31c946'::uuid, '857b5bb5-c4e9-4035-b068-910f9eb4b9a2'::uuid, 'audio8', 'completed', 'fc-01M9YX1ZJ56CYB87MF8HY33C50', 'generations/a186d9a6-e45e-429d-be3d-7b757b31c946.wav', '26.134004', '7.569705', 'NVIDIA L4', '2367853056', '2805989376', NULL, '2026-12-16T07:46:17.012415Z'::timestamptz, '2026-12-16T07:47:03.116058Z'::timestamptz),
    ('a7120d9f-1b28-4cad-b242-e7ad45d9a354'::uuid, 'bcca0b13-61cc-44d5-9e78-ee8477569268'::uuid, 'zonos3-mini', 'completed', 'fc-01M9YX7G4640584H9MH1YXFXP6', 'generations/a7120d9f-1b28-4cad-b242-e7ad45d9a354.wav', '5.730118', '4.4', 'NVIDIA L4', '2672382976', '2766143488', NULL, '2026-12-16T07:49:18.60253Z'::timestamptz, '2026-12-16T07:49:43.904779Z'::timestamptz),
    ('aabcda7c-ad46-427b-a31a-b9b158b661ac'::uuid, '61891b59-fbcd-4842-8f8c-a762575f18f6'::uuid, 'voxtream3', 'completed', 'fc-01M9ZDMGDBQJRCYAC7G9W8EEZG', 'generations/aabcda7c-ad46-427b-a31a-b9b158b661ac.wav', '37.405783', '27.84', 'Tesla T4', '1955250688', '2644508672', NULL, '2026-12-16T12:36:00.660204Z'::timestamptz, '2026-12-16T12:37:41.293082Z'::timestamptz),
    ('ab739d8f-c730-4523-b9ce-c4a3182e7c92'::uuid, '66977215-e234-4b7c-9074-993d49841b1d'::uuid, 'voxcpm2', 'completed', 'fc-01M9ZEBXAPSJJBAK7W8SYEFXZY', 'generations/ab739d8f-c730-4523-b9ce-c4a3182e7c92.wav', '18.495787', '6.72', 'Tesla T4', '5913787392', '6352273408', NULL, '2026-12-16T12:48:44.852211Z'::timestamptz, '2026-12-16T12:51:11.51771Z'::timestamptz),
    ('ae37b575-55b2-44a1-a6e3-7df40530ca9e'::uuid, '9b187587-1ae6-421b-b185-bf2ab93b60c8'::uuid, 'voxtream3', 'completed', 'fc-01M9YWFGPV6GWA19EK74Q0MDCV', 'generations/ae37b575-55b2-44a1-a6e3-7df40530ca9e.wav', '3.604517', '5.04', 'Tesla T4', '1949489664', '2275409920', NULL, '2026-12-16T07:36:12.16894Z'::timestamptz, '2026-12-16T07:36:20.072228Z'::timestamptz),
    ('b5a4039a-474b-42e8-ac8d-254a201377b8'::uuid, '9b187587-1ae6-421b-b185-bf2ab93b60c8'::uuid, 'omnivoice', 'completed', 'fc-01M9YWFGN6F20BQSYGJNV318SW', 'generations/b5a4039a-474b-42e8-ac8d-254a201377b8.wav', '8.26764', '12.05', 'Tesla T4', '2337019904', '2894069760', NULL, '2026-12-16T07:36:12.16894Z'::timestamptz, '2026-12-16T07:36:30.268414Z'::timestamptz),
    ('bedfaa17-5110-4f4d-af41-4cb68583844c'::uuid, '857b5bb5-c4e9-4035-b068-910f9eb4b9a2'::uuid, 'voxcpm2', 'completed', 'fc-01M9YX1ZHCRV1VK0ASS7DQXPM0', 'generations/bedfaa17-5110-4f4d-af41-4cb68583844c.wav', '5.111728', '4.32', 'NVIDIA L4', '5893661696', '6891241472', NULL, '2026-12-16T07:46:17.012415Z'::timestamptz, '2026-12-16T07:48:57.523976Z'::timestamptz),
    ('c5fdb4ea-7636-4776-a4eb-647498cc3fde'::uuid, '068320c8-4da7-482b-b1b2-a8923273a576'::uuid, 'voxcpm2', 'completed', 'fc-01M9YWFEB522X98DDWDPB80BZ0', 'generations/c5fdb4ea-7636-4776-a4eb-647498cc3fde.wav', '2.008035', '0.96', 'NVIDIA L4', '5844248576', '6740246528', NULL, '2026-12-16T07:36:09.919189Z'::timestamptz, '2026-12-16T07:40:28.217325Z'::timestamptz),
    ('cb5b9681-0f78-4baf-b87b-a0c6225d5dd4'::uuid, 'f6f07e68-a523-44ae-a394-e210bc293e6b'::uuid, 'voxcpm2', 'completed', 'fc-01M9XEDMMP8SPND81XHRFADH91', 'generations/cb5b9681-0f78-4baf-b87b-a0c6225d5dd4.wav', '10.883943', '4.16', 'Tesla T4', '5907988480', '6111100928', NULL, '2026-12-15T18:11:12.586797Z'::timestamptz, '2026-12-15T18:13:26.404137Z'::timestamptz),
    ('cd8ef5fa-f439-46d4-8762-2581901b4c5a'::uuid, '85c6c9ce-2660-4d59-bb23-780b557ea123'::uuid, 'omnivoice', 'completed', 'fc-01M9YX73TT94F424RB76V40MPC', 'generations/cd8ef5fa-f439-46d4-8762-2581901b4c5a.wav', '6.02894', '6.96', 'NVIDIA L4', '2328210944', '2371878912', NULL, '2026-12-16T07:49:05.801927Z'::timestamptz, '2026-12-16T07:49:39.58153Z'::timestamptz),
    ('ce02af3b-886e-44e6-923a-418456d20249'::uuid, 'a921c284-aca0-4109-9e65-090019459dee'::uuid, 'omnivoice', 'completed', 'fc-01M9ZDEHQNJH35HCVG0E8RK474', 'generations/ce02af3b-886e-44e6-923a-418456d20249.wav', '4.792422', '4.16', 'Tesla T4', '2118222336', '2279604224', NULL, '2026-12-16T12:32:43.85333Z'::timestamptz, '2026-12-16T12:33:09.960284Z'::timestamptz),
    ('ce5422ab-b3ec-4c3a-b28f-80a61addfaa4'::uuid, 'bfeac5a1-6b8b-472b-8a0d-2438fae91780'::uuid, 'zonos3-mini', 'completed', 'fc-01M9RWV12TG8JYX8SB78VTN7N5', 'generations/ce5422ab-b3ec-4c3a-b28f-80a61addfaa4.wav', '3.400123', '3.333333', 'NVIDIA A10', '2657659392', '2734686208', NULL, '2026-12-13T23:46:58.516095Z'::timestamptz, '2026-12-13T23:47:21.965775Z'::timestamptz),
    ('d3f74133-457a-4164-b5af-0dad081ed565'::uuid, 'ecd51add-ed2b-4b3a-ad07-8a841dc1ef9e'::uuid, 'voxcpm2', 'completed', 'fc-01M9RWXWYY3DEXD7MY25B65XDK', 'generations/d3f74133-457a-4164-b5af-0dad081ed565.wav', '1.681449', '2.4', 'NVIDIA A10', '6003159552', '6759120896', NULL, '2026-12-13T23:48:36.395388Z'::timestamptz, '2026-12-13T23:48:42.946773Z'::timestamptz),
    ('d624ae36-849b-4b0f-8e48-9a9787c46abd'::uuid, '4c8637d2-2179-4e4c-ac1e-4ca2c9859c1d'::uuid, 'voxtream3', 'completed', 'fc-01M9YWE05CR504ZW4HQKXAFAM2', 'generations/d624ae36-849b-4b0f-8e48-9a9787c46abd.wav', '19.013359', '1.52', 'Tesla T4', '1783538176', '2311061504', NULL, '2026-12-16T07:35:18.531618Z'::timestamptz, '2026-12-16T07:36:12.740175Z'::timestamptz),
    ('d72777c1-967d-486f-bbe1-c8f9722accd8'::uuid, 'daf3eb02-b932-4faf-8ae4-a3e6f986e900'::uuid, 'zonos3-mini', 'completed', 'fc-01M9ZDXDJF8XQEXXDTW1T1P63S', 'generations/d72777c1-967d-486f-bbe1-c8f9722accd8.wav', '3.987127', '3.133333', 'Tesla T4', '2658813952', '2730491904', NULL, '2026-12-16T12:40:50.56026Z'::timestamptz, '2026-12-16T12:41:15.489654Z'::timestamptz),
    ('d88054e5-8988-4c0b-bfba-b295602c4da1'::uuid, 'bcca0b13-61cc-44d5-9e78-ee8477569268'::uuid, 'voxcpm2', 'completed', 'fc-01M9YX7G7YFEKJ51X54S5EQFYT', 'generations/d88054e5-8988-4c0b-bfba-b295602c4da1.wav', '7.816181', '7.68', 'NVIDIA L4', '5925786112', '6824132608', NULL, '2026-12-16T07:49:18.60253Z'::timestamptz, '2026-12-16T07:52:02.664802Z'::timestamptz),
    ('dabbc178-b1d9-46f3-87c1-9e208bd100b6'::uuid, 'bcca0b13-61cc-44d5-9e78-ee8477569268'::uuid, 'audio8', 'completed', 'fc-01M9YX7G7ZXVF6G7F47TGNYCA4', 'generations/dabbc178-b1d9-46f3-87c1-9e208bd100b6.wav', '19.005467', '5.15483', 'NVIDIA L4', '2223095296', '2516582400', NULL, '2026-12-16T07:49:18.60253Z'::timestamptz, '2026-12-16T07:49:58.225342Z'::timestamptz),
    ('db5c808b-eafc-4632-8f29-503f7306fc6e'::uuid, '9b187587-1ae6-421b-b185-bf2ab93b60c8'::uuid, 'zonos3-mini', 'completed', 'fc-01M9YWFH3R24CAB31B0AP4HJCD', 'generations/db5c808b-eafc-4632-8f29-503f7306fc6e.wav', '4.394172', '8.933333', 'Tesla T4', '2731722240', '2889875456', NULL, '2026-12-16T07:36:12.16894Z'::timestamptz, '2026-12-16T07:37:31.018964Z'::timestamptz),
    ('dbf52627-6b8e-42ce-9024-a8bfce5b1b0c'::uuid, '5e7f7a7d-3faa-4f92-910a-d29a56bc3aa5'::uuid, 'omnivoice', 'completed', 'fc-01M9XDV1M4VMKQGBX74VYB8V61', 'generations/dbf52627-6b8e-42ce-9024-a8bfce5b1b0c.wav', '6.827521', '10.18', 'Tesla T4', '2193311744', '2388656128', NULL, '2026-12-15T18:01:00.57835Z'::timestamptz, '2026-12-15T18:01:45.371955Z'::timestamptz),
    ('dc759f43-8cff-4648-8e31-97abcd7bf8e4'::uuid, '66977215-e234-4b7c-9074-993d49841b1d'::uuid, 'voxtream3', 'completed', 'fc-01M9ZEBXJ4NWQJGEMYEQ77FH6M', 'generations/dc759f43-8cff-4648-8e31-97abcd7bf8e4.wav', '24.315555', '7.44', 'Tesla T4', '1818342912', '2376073216', NULL, '2026-12-16T12:48:44.852211Z'::timestamptz, '2026-12-16T12:49:44.989326Z'::timestamptz),
    ('de2795c9-b719-48b5-84e0-b06bcdddc243'::uuid, 'bfeac5a1-6b8b-472b-8a0d-2438fae91780'::uuid, 'audio8', 'completed', 'fc-01M9RWV17D7SQQ4JJN9FBPW6GE', 'generations/de2795c9-b719-48b5-84e0-b06bcdddc243.wav', '9.339336', '3.529433', 'NVIDIA A10', '2142457344', '2220883968', NULL, '2026-12-13T23:46:58.516095Z'::timestamptz, '2026-12-13T23:47:27.454103Z'::timestamptz),
    ('e0d803e2-37a5-4240-8335-e24cfc19ec22'::uuid, '0bb45a10-edbe-4264-9a23-123f38c312a0'::uuid, 'omnivoice', 'completed', 'fc-01M9S0BAGPZW3PB95FFRCEQ8K8', 'generations/e0d803e2-37a5-4240-8335-e24cfc19ec22.wav', '5.770465', '8.08', 'Tesla T4', '2148160000', '2260729856', NULL, '2026-12-14T00:48:18.776686Z'::timestamptz, '2026-12-14T00:48:56.655139Z'::timestamptz),
    ('e3b2af63-788f-4390-aa98-f694e1b190ea'::uuid, '068320c8-4da7-482b-b1b2-a8923273a576'::uuid, 'audio8', 'completed', 'fc-01M9YWFET5JP6GRDX09T8MG6B2', 'generations/e3b2af63-788f-4390-aa98-f694e1b190ea.wav', '1.749599', '0.464399', 'Tesla T4', '2266650624', '2598371328', NULL, '2026-12-16T07:36:09.919189Z'::timestamptz, '2026-12-16T07:36:18.707681Z'::timestamptz),
    ('e3b603be-5f64-443e-8024-d6f77dfd4cf3'::uuid, '11a632e5-c2ce-42e9-86ab-c1a6bc951b4b'::uuid, 'zonos3-mini', 'completed', 'fc-01M9YWZC9ZP48T11PV8JPSTEWT', 'generations/e3b603be-5f64-443e-8024-d6f77dfd4cf3.wav', '6.724739', '6.533333', 'NVIDIA L4', '2704361984', '2782920704', NULL, '2026-12-16T07:44:49.007232Z'::timestamptz, '2026-12-16T07:45:19.904147Z'::timestamptz),
    ('e4d2f3cb-35f1-44a4-90ce-d22d43445c62'::uuid, 'ecd51add-ed2b-4b3a-ad07-8a841dc1ef9e'::uuid, 'omnivoice', 'completed', 'fc-01M9RWXX9PHBPS04K7NN1NT1H5', 'generations/e4d2f3cb-35f1-44a4-90ce-d22d43445c62.wav', '4.928931', '3.48', 'Tesla T4', '2213845504', '2371878912', NULL, '2026-12-13T23:48:36.395388Z'::timestamptz, '2026-12-13T23:48:59.502238Z'::timestamptz),
    ('e4e2aaf3-3905-442d-bd88-0894c2b0dd2f'::uuid, '4c8637d2-2179-4e4c-ac1e-4ca2c9859c1d'::uuid, 'zonos3-mini', 'completed', 'fc-01M9YWE0HAJGCKP6RNNTZ2J1PY', 'generations/e4e2aaf3-3905-442d-bd88-0894c2b0dd2f.wav', '3.671494', '2', 'Tesla T4', '2649652736', '2720006144', NULL, '2026-12-16T07:35:18.531618Z'::timestamptz, '2026-12-16T07:35:45.790915Z'::timestamptz),
    ('e8d574b6-ffd5-4156-9761-689ed1d28fb7'::uuid, 'e97a5085-ec61-4b1a-9c56-26d8b288d85b'::uuid, 'audio8', 'completed', 'fc-01M9RZG8VPC438K23QRFV0G4M0', 'generations/e8d574b6-ffd5-4156-9761-689ed1d28fb7.wav', '17.535308', '5.851429', 'Tesla T4', '2580156928', '3011510272', NULL, '2026-12-14T00:33:30.645348Z'::timestamptz, '2026-12-14T00:34:13.727439Z'::timestamptz),
    ('e9b6e562-3a59-43b9-a792-b9bab59e2fa4'::uuid, '522f0b9f-452e-45f1-8ff0-e9d52419945e'::uuid, 'voxcpm2', 'completed', 'fc-01M9W5V0HQAQGYHQW158V93WAK', 'generations/e9b6e562-3a59-43b9-a792-b9bab59e2fa4.wav', '6.94155', '2.24', 'Tesla T4', '5909435904', '6333399040', NULL, '2026-12-15T06:21:59.916411Z'::timestamptz, '2026-12-15T06:25:05.238706Z'::timestamptz),
    ('eca318da-e7b9-4a3e-82f6-cfb07f5b5366'::uuid, 'f6f07e68-a523-44ae-a394-e210bc293e6b'::uuid, 'audio8', 'completed', 'fc-01M9XEDMMVJ9BKKF5MWHYDK7JP', 'generations/eca318da-e7b9-4a3e-82f6-cfb07f5b5366.wav', '21.743399', '6.083628', 'NVIDIA L4', '2279871488', '2657091584', NULL, '2026-12-15T18:11:12.586797Z'::timestamptz, '2026-12-15T18:11:58.016156Z'::timestamptz),
    ('f78c4f73-354f-4e0d-ad23-53e161e18c30'::uuid, 'a921c284-aca0-4109-9e65-090019459dee'::uuid, 'zonos3-mini', 'completed', 'fc-01M9ZDEHQEATKH2F8PBDKN9QQV', 'generations/f78c4f73-354f-4e0d-ad23-53e161e18c30.wav', '4.408203', '4.133333', 'Tesla T4', '2687600128', '2740977664', NULL, '2026-12-16T12:32:43.85333Z'::timestamptz, '2026-12-16T12:33:08.546103Z'::timestamptz),
    ('f8855f02-eabf-425a-a128-390c815eb033'::uuid, 'fb35b221-9a6e-46fe-9e68-b45af18e08de'::uuid, 'voxcpm2', 'completed', 'fc-01M9YWNJ3EA7GFNMMYFTN210XQ', 'generations/f8855f02-eabf-425a-a128-390c815eb033.wav', '2.668339', '1.6', 'NVIDIA L4', '5836916736', '6662651904', NULL, '2026-12-16T07:39:29.821463Z'::timestamptz, '2026-12-16T07:42:06.599036Z'::timestamptz);

INSERT INTO _import_ranks (source_request_id, source_generation_id, rank, created_at) VALUES
    ('0bb45a10-edbe-4264-9a23-123f38c312a0'::uuid, '223baf05-3473-48dd-b70a-493a3899586c'::uuid, 1, '2026-12-14T00:51:50.350576Z'::timestamptz),
    ('0bb45a10-edbe-4264-9a23-123f38c312a0'::uuid, '52a9c689-3ca3-4771-bbfc-ddefddf03a97'::uuid, 2, '2026-12-14T00:51:50.350576Z'::timestamptz),
    ('0bb45a10-edbe-4264-9a23-123f38c312a0'::uuid, 'e0d803e2-37a5-4240-8335-e24cfc19ec22'::uuid, 3, '2026-12-14T00:51:50.350576Z'::timestamptz),
    ('0bb45a10-edbe-4264-9a23-123f38c312a0'::uuid, '403d008c-b272-4d01-97fd-90de68d8e3f8'::uuid, 4, '2026-12-14T00:51:50.350576Z'::timestamptz),
    ('11a632e5-c2ce-42e9-86ab-c1a6bc951b4b'::uuid, '814faa2a-b166-4984-8cf5-b4e07261cebf'::uuid, 1, '2026-12-16T07:48:26.408551Z'::timestamptz),
    ('11a632e5-c2ce-42e9-86ab-c1a6bc951b4b'::uuid, 'a093d0b2-23c9-464a-bf1a-3df8daec9663'::uuid, 2, '2026-12-16T07:48:26.408551Z'::timestamptz),
    ('11a632e5-c2ce-42e9-86ab-c1a6bc951b4b'::uuid, '1d92fc06-961e-4ef6-8811-ed7f7ca0e035'::uuid, 3, '2026-12-16T07:48:26.408551Z'::timestamptz),
    ('11a632e5-c2ce-42e9-86ab-c1a6bc951b4b'::uuid, '2d16e5ae-7e7c-4d2b-bd71-6dea42910464'::uuid, 4, '2026-12-16T07:48:26.408551Z'::timestamptz),
    ('11a632e5-c2ce-42e9-86ab-c1a6bc951b4b'::uuid, 'e3b603be-5f64-443e-8024-d6f77dfd4cf3'::uuid, 5, '2026-12-16T07:48:26.408551Z'::timestamptz),
    ('4c8637d2-2179-4e4c-ac1e-4ca2c9859c1d'::uuid, '318f03f2-dfbd-49aa-b7aa-9e1165fd8209'::uuid, 1, '2026-12-16T07:39:36.612333Z'::timestamptz),
    ('4c8637d2-2179-4e4c-ac1e-4ca2c9859c1d'::uuid, 'e4e2aaf3-3905-442d-bd88-0894c2b0dd2f'::uuid, 2, '2026-12-16T07:39:36.612333Z'::timestamptz),
    ('4c8637d2-2179-4e4c-ac1e-4ca2c9859c1d'::uuid, '08187da4-9a98-410a-9242-20b04b46c50b'::uuid, 3, '2026-12-16T07:39:36.612333Z'::timestamptz),
    ('4c8637d2-2179-4e4c-ac1e-4ca2c9859c1d'::uuid, 'd624ae36-849b-4b0f-8e48-9a9787c46abd'::uuid, 4, '2026-12-16T07:39:36.612333Z'::timestamptz),
    ('4c8637d2-2179-4e4c-ac1e-4ca2c9859c1d'::uuid, '551bcd79-f4b7-40b1-aeff-299201b53356'::uuid, 5, '2026-12-16T07:39:36.612333Z'::timestamptz),
    ('522f0b9f-452e-45f1-8ff0-e9d52419945e'::uuid, 'e9b6e562-3a59-43b9-a792-b9bab59e2fa4'::uuid, 1, '2026-12-15T06:26:17.34193Z'::timestamptz),
    ('522f0b9f-452e-45f1-8ff0-e9d52419945e'::uuid, '5bbe5475-dcd0-420c-8fe8-c327be287934'::uuid, 2, '2026-12-15T06:26:17.34193Z'::timestamptz),
    ('522f0b9f-452e-45f1-8ff0-e9d52419945e'::uuid, '11a892cf-fb8a-407f-996e-203574e0cb0b'::uuid, 3, '2026-12-15T06:26:17.34193Z'::timestamptz),
    ('522f0b9f-452e-45f1-8ff0-e9d52419945e'::uuid, '245a7620-dc84-4f6c-868f-e244736fed08'::uuid, 4, '2026-12-15T06:26:17.34193Z'::timestamptz),
    ('5e7f7a7d-3faa-4f92-910a-d29a56bc3aa5'::uuid, '4672a10e-0496-4b3b-a5ab-85218b8bc066'::uuid, 1, '2026-12-15T18:04:51.343708Z'::timestamptz),
    ('5e7f7a7d-3faa-4f92-910a-d29a56bc3aa5'::uuid, 'dbf52627-6b8e-42ce-9024-a8bfce5b1b0c'::uuid, 2, '2026-12-15T18:04:51.343708Z'::timestamptz),
    ('5e7f7a7d-3faa-4f92-910a-d29a56bc3aa5'::uuid, '31961eb8-4e96-4606-bf26-e4c95999b326'::uuid, 3, '2026-12-15T18:04:51.343708Z'::timestamptz),
    ('5e7f7a7d-3faa-4f92-910a-d29a56bc3aa5'::uuid, '45070218-3b8a-4bfc-8364-d351dbe9346f'::uuid, 4, '2026-12-15T18:04:51.343708Z'::timestamptz),
    ('5e7f7a7d-3faa-4f92-910a-d29a56bc3aa5'::uuid, '89b42654-ab47-4551-a7cc-a9b34788b942'::uuid, 5, '2026-12-15T18:04:51.343708Z'::timestamptz),
    ('66977215-e234-4b7c-9074-993d49841b1d'::uuid, '1b46a195-a154-4c88-95ee-905cf41bbc8c'::uuid, 1, '2026-12-16T12:53:01.177265Z'::timestamptz),
    ('66977215-e234-4b7c-9074-993d49841b1d'::uuid, 'ab739d8f-c730-4523-b9ce-c4a3182e7c92'::uuid, 2, '2026-12-16T12:53:01.177265Z'::timestamptz),
    ('66977215-e234-4b7c-9074-993d49841b1d'::uuid, 'dc759f43-8cff-4648-8e31-97abcd7bf8e4'::uuid, 3, '2026-12-16T12:53:01.177265Z'::timestamptz),
    ('66977215-e234-4b7c-9074-993d49841b1d'::uuid, '5205ac6c-f31e-456c-a611-058b35c71758'::uuid, 4, '2026-12-16T12:53:01.177265Z'::timestamptz),
    ('66977215-e234-4b7c-9074-993d49841b1d'::uuid, '4d1c2b79-9a32-4b99-8dbf-f72c8431149d'::uuid, 5, '2026-12-16T12:53:01.177265Z'::timestamptz),
    ('a921c284-aca0-4109-9e65-090019459dee'::uuid, '4aa7fa8d-5f4a-45ca-821b-65c3c3cea270'::uuid, 1, '2026-12-16T12:36:31.205317Z'::timestamptz),
    ('a921c284-aca0-4109-9e65-090019459dee'::uuid, 'ce02af3b-886e-44e6-923a-418456d20249'::uuid, 2, '2026-12-16T12:36:31.205317Z'::timestamptz),
    ('a921c284-aca0-4109-9e65-090019459dee'::uuid, '4dd31709-6db6-4be5-817e-5404fd6bc6b9'::uuid, 3, '2026-12-16T12:36:31.205317Z'::timestamptz),
    ('a921c284-aca0-4109-9e65-090019459dee'::uuid, '16e364dc-39f8-4afd-abe2-403ca84aa847'::uuid, 4, '2026-12-16T12:36:31.205317Z'::timestamptz),
    ('a921c284-aca0-4109-9e65-090019459dee'::uuid, 'f78c4f73-354f-4e0d-ad23-53e161e18c30'::uuid, 5, '2026-12-16T12:36:31.205317Z'::timestamptz),
    ('daf3eb02-b932-4faf-8ae4-a3e6f986e900'::uuid, '7c3c246e-9b9d-4101-904d-481fd2925b00'::uuid, 1, '2026-12-16T12:43:31.255419Z'::timestamptz),
    ('daf3eb02-b932-4faf-8ae4-a3e6f986e900'::uuid, '6e5acdbf-9815-4561-88c3-05f9aa7a25c0'::uuid, 2, '2026-12-16T12:43:31.255419Z'::timestamptz),
    ('daf3eb02-b932-4faf-8ae4-a3e6f986e900'::uuid, '3d1d7b9a-2b23-42cf-9744-4cfef4a3bb4f'::uuid, 3, '2026-12-16T12:43:31.255419Z'::timestamptz),
    ('daf3eb02-b932-4faf-8ae4-a3e6f986e900'::uuid, '4e52cd63-efa4-42da-bcc1-f5e59219c903'::uuid, 4, '2026-12-16T12:43:31.255419Z'::timestamptz),
    ('daf3eb02-b932-4faf-8ae4-a3e6f986e900'::uuid, 'd72777c1-967d-486f-bbe1-c8f9722accd8'::uuid, 5, '2026-12-16T12:43:31.255419Z'::timestamptz),
    ('e97a5085-ec61-4b1a-9c56-26d8b288d85b'::uuid, '06857923-e9e1-485c-a12c-c67a2c0a4efe'::uuid, 1, '2026-12-14T00:38:03.488975Z'::timestamptz),
    ('e97a5085-ec61-4b1a-9c56-26d8b288d85b'::uuid, 'e8d574b6-ffd5-4156-9761-689ed1d28fb7'::uuid, 2, '2026-12-14T00:38:03.488975Z'::timestamptz),
    ('e97a5085-ec61-4b1a-9c56-26d8b288d85b'::uuid, '9fc0c86e-68b2-4c7f-b679-df2b2dfe10df'::uuid, 3, '2026-12-14T00:38:03.488975Z'::timestamptz),
    ('e97a5085-ec61-4b1a-9c56-26d8b288d85b'::uuid, '535feac7-9d5b-49d5-8710-705932655fb8'::uuid, 4, '2026-12-14T00:38:03.488975Z'::timestamptz),
    ('ecd51add-ed2b-4b3a-ad07-8a841dc1ef9e'::uuid, '44cfbe23-f88b-400f-926c-7a76d1aac5d9'::uuid, 1, '2026-12-13T23:50:30.191213Z'::timestamptz),
    ('ecd51add-ed2b-4b3a-ad07-8a841dc1ef9e'::uuid, 'd3f74133-457a-4164-b5af-0dad081ed565'::uuid, 2, '2026-12-13T23:50:30.191213Z'::timestamptz),
    ('ecd51add-ed2b-4b3a-ad07-8a841dc1ef9e'::uuid, '4995d166-1aec-4e2e-b269-feac27270482'::uuid, 3, '2026-12-13T23:50:30.191213Z'::timestamptz),
    ('ecd51add-ed2b-4b3a-ad07-8a841dc1ef9e'::uuid, 'e4d2f3cb-35f1-44a4-90ce-d22d43445c62'::uuid, 4, '2026-12-13T23:50:30.191213Z'::timestamptz),
    ('fb35b221-9a6e-46fe-9e68-b45af18e08de'::uuid, '7404999a-08e7-49ef-970f-9dd761c2d3d4'::uuid, 1, '2026-12-16T07:43:25.378817Z'::timestamptz),
    ('fb35b221-9a6e-46fe-9e68-b45af18e08de'::uuid, '70f3f36f-6265-4ae4-9958-f5d1a7e55fb2'::uuid, 2, '2026-12-16T07:43:25.378817Z'::timestamptz),
    ('fb35b221-9a6e-46fe-9e68-b45af18e08de'::uuid, '7b06a288-66f7-45be-82ab-8d3edeea0288'::uuid, 3, '2026-12-16T07:43:25.378817Z'::timestamptz),
    ('fb35b221-9a6e-46fe-9e68-b45af18e08de'::uuid, '1d2f2a7f-43fc-4b75-ab5f-77cb6c454366'::uuid, 4, '2026-12-16T07:43:25.378817Z'::timestamptz),
    ('fb35b221-9a6e-46fe-9e68-b45af18e08de'::uuid, 'f8855f02-eabf-425a-a128-390c815eb033'::uuid, 5, '2026-12-16T07:43:25.378817Z'::timestamptz);

INSERT INTO public.voices (owner_login, original_filename, audio_object_key, transcript, created_at)
SELECT owner_login, original_filename, audio_object_key, transcript, created_at
FROM _import_voices
ORDER BY source_id;

INSERT INTO _voice_id_map (source_id, target_id)
SELECT source.source_id, target.id
FROM _import_voices AS source
JOIN public.voices AS target USING (audio_object_key);

WITH inserted AS (
    INSERT INTO public.generation_requests (
        voice_id, owner_login, text, reference_text, status, created_at, updated_at, finished_at
    )
    SELECT voice_map.target_id, source.owner_login, source.text, source.reference_text,
           source.status, source.created_at, source.updated_at, source.finished_at
    FROM _import_requests AS source
    JOIN _voice_id_map AS voice_map ON voice_map.source_id = source.source_voice_id
    ORDER BY source.source_id
    RETURNING id, voice_id
)
INSERT INTO _request_id_map (source_id, target_id)
SELECT source.source_id, inserted.id
FROM _import_requests AS source
JOIN _voice_id_map AS voice_map ON voice_map.source_id = source.source_voice_id
JOIN inserted ON inserted.voice_id = voice_map.target_id;

WITH inserted AS (
    INSERT INTO public.generations (
        request_id, model_id, status, inference_call_id, audio_object_key,
        inference_seconds, audio_duration_seconds, gpu_model,
        gpu_peak_memory_allocated_bytes, gpu_peak_memory_reserved_bytes, error,
        created_at, finished_at
    )
    SELECT request_map.target_id, model.id, source.status, source.inference_call_id,
           source.audio_object_key, source.inference_seconds, source.audio_duration_seconds,
           source.gpu_model, source.gpu_peak_memory_allocated_bytes,
           source.gpu_peak_memory_reserved_bytes, source.error, source.created_at, source.finished_at
    FROM _import_generations AS source
    JOIN _request_id_map AS request_map ON request_map.source_id = source.source_request_id
    JOIN public.models AS model ON model.name = source.model_name
    ORDER BY source.source_id
    RETURNING id, request_id, model_id
)
INSERT INTO _generation_id_map (source_id, target_id)
SELECT source.source_id, inserted.id
FROM _import_generations AS source
JOIN _request_id_map AS request_map ON request_map.source_id = source.source_request_id
JOIN public.models AS model ON model.name = source.model_name
JOIN inserted ON inserted.request_id = request_map.target_id AND inserted.model_id = model.id;

INSERT INTO public.generation_ranks (request_id, generation_id, rank, created_at)
SELECT request_map.target_id, generation_map.target_id, source.rank, source.created_at
FROM _import_ranks AS source
JOIN _request_id_map AS request_map ON request_map.source_id = source.source_request_id
JOIN _generation_id_map AS generation_map ON generation_map.source_id = source.source_generation_id
ORDER BY source.source_request_id, source.rank;

DO $$
BEGIN
    IF (SELECT count(*) FROM _voice_id_map) <> (SELECT count(*) FROM _import_voices) THEN
        RAISE EXCEPTION 'Не все голоса сопоставились с целевыми ID';
    END IF;
    IF (SELECT count(*) FROM _request_id_map) <> (SELECT count(*) FROM _import_requests) THEN
        RAISE EXCEPTION 'Не все запросы сопоставились с целевыми ID';
    END IF;
    IF (SELECT count(*) FROM _generation_id_map) <> (SELECT count(*) FROM _import_generations) THEN
        RAISE EXCEPTION 'Не все генерации сопоставились с целевыми ID';
    END IF;
    IF (SELECT count(*) FROM _import_ranks) <> (SELECT count(*) FROM public.generation_ranks r
        JOIN _request_id_map rm ON rm.target_id = r.request_id
        JOIN _generation_id_map gm ON gm.target_id = r.generation_id) THEN
        RAISE EXCEPTION 'Не все оценки импортировались';
    END IF;
END $$;

SELECT request.owner_login, count(DISTINCT request.id) AS requests,
       count(DISTINCT generation.id) AS generations,
       count(DISTINCT rank.generation_id) AS ranks
FROM _request_id_map AS request_map
JOIN public.generation_requests AS request ON request.id = request_map.target_id
LEFT JOIN public.generations AS generation ON generation.request_id = request.id
LEFT JOIN public.generation_ranks AS rank ON rank.request_id = request.id
GROUP BY request.owner_login
ORDER BY request.owner_login;

COMMIT;
