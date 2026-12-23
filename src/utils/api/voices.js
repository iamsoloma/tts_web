import { apiAddress, getClaims, getCurrentLogin, getToken } from "./api.js";

const voicesRoute = apiAddress + "/voices";
const voiceFields = "id,owner_login,original_filename,audio_object_key,transcript,created_at";

export const getVoices = async ({
  page = 1,
  amount = 10,
  sort = { field: "id", direction: "asc" },
  filters = {},
} = {}) => {
  // возраст растёт при убывании даты рождения, поэтому для age направление переворачивается
  const field = sort.field;
  const direction = sort.direction;

  const params = new URLSearchParams({
    select: voiceFields,
    order: `${field}.${direction},id.asc`,
    limit: amount,
    offset: (page - 1) * amount,
  });

  if (!getClaims()?.isAdmin) {
    params.set("owner_login", `eq.${getCurrentLogin()}`);
  }

  if (filters.created_at) {
    params.set("created_at", `gte.${filters.created_at}`);
  }

  const res = await fetch(`${voicesRoute}?${params}`, {
    headers: { Authorization: `Bearer ${getToken()}`, Prefer: "count=exact" },
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  const total = Number(res.headers.get("Content-Range").split("/")[1]);

  return { items: await res.json(), total };
};

export const getVoice = async (id) => {
  const params = new URLSearchParams({ id: `eq.${id}`, select: voiceFields });

  if (!getClaims()?.isAdmin) {
    params.set("owner_login", `eq.${getCurrentLogin()}`);
  }

  const res = await fetch(`${voicesRoute}?${params}`, { headers: { Authorization: `Bearer ${getToken()}` } });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  const [voice] = await res.json();

  return voice;
};

export const deleteVoice = async (id) => {
  const params = new URLSearchParams({ id: `eq.${id}` });

  if (!getClaims()?.isAdmin) {
    params.set("owner_login", `eq.${getCurrentLogin()}`);
  }

  const res = await fetch(`${voicesRoute}?${params}`, {
    method: "DELETE",
    headers: { Authorization: `Bearer ${getToken()}` },
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

//id,original_filename,audio_object_key,transcript,created_at
const voicePayload = ({ original_filename, audio_object_key, transcript, created_at }) => ({
  original_filename,
  audio_object_key,
  transcript,
  created_at,
});

export const addVoice = async (voice) => {
  const ownerLogin = getCurrentLogin();

  if (!ownerLogin) {
    throw new Error("Не удалось определить пользователя");
  }

  const res = await fetch(voicesRoute, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${getToken()}`,
      Prefer: "return=representation",
    },
    body: JSON.stringify({ ...voicePayload(voice), owner_login: ownerLogin }),
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  const [createdVoice] = await res.json();

  if (!createdVoice) {
    throw new Error("Сервер не вернул созданный голос");
  }

  return createdVoice;
};

export const updateVoice = async (id, voice) => {
  const params = new URLSearchParams({ id: `eq.${id}` });

  if (!getClaims()?.isAdmin) {
    params.set("owner_login", `eq.${getCurrentLogin()}`);
  }

  const res = await fetch(`${voicesRoute}?${params}`, {
    method: "PATCH",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${getToken()}` },
    body: JSON.stringify(voicePayload(voice)),
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

//id,original_filename,audio_object_key,transcript,created_at
export const validateVoiceData = (voice) => {
  const errors = {};
  const originalFilename = (voice.original_filename ?? "").trim();
  const audioObjectKey = (voice.audio_object_key ?? "").trim();
  const transcript = (voice.transcript ?? "").trim();
  const created_at = voice.created_at;
  const date = new Date(created_at);
  const isDateValid = created_at && !Number.isNaN(date.getTime()) && date.toISOString().slice(0, 10) === created_at;

  if (!originalFilename) {
    errors["original_filename"] = ["Имя файла должно быть заполнено"];
  }

  if (!audioObjectKey) {
    errors["audio_object_key"] = ["Ключ объекта аудио должен быть заполнен"];
  }

  if (!transcript) {
    errors["transcript"] = ["Транскрипт должен быть заполнен"];
  }

  if (!isDateValid) {
    errors["created_at"] = ["Дата создания должна быть заполнена"];
  }

  return errors;
};
