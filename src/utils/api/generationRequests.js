import { apiAddress, getClaims, getCurrentLogin, getToken } from "./api.js";

const generationRequestsRoute = apiAddress + "/generation_requests";
const generationRequestFields = "id,voice_id,owner_login,text,reference_text,status,created_at,updated_at,finished_at";

export const getGenerationRequests = async ({
  page = 1,
  amount = 10,
  sort = { field: "id", direction: "asc" },
  filters = {},
} = {}) => {
  const params = new URLSearchParams({
    select: generationRequestFields,
    order: `${sort.field}.${sort.direction},id.asc`,
    limit: amount,
    offset: (page - 1) * amount,
  });

  if (!getClaims()?.isAdmin) {
    params.set("owner_login", `eq.${getCurrentLogin()}`);
  }

  if (filters.voice_id) {
    params.set("voice_id", `eq.${filters.voice_id}`);
  }

  if (filters.status) {
    params.set("status", `eq.${filters.status}`);
  }

  const res = await fetch(`${generationRequestsRoute}?${params}`, {
    headers: { Authorization: `Bearer ${getToken()}`, Prefer: "count=exact" },
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  const total = Number(res.headers.get("Content-Range").split("/")[1]);

  return { items: await res.json(), total };
};

export const getGenerationRequest = async (id) => {
  const params = new URLSearchParams({ id: `eq.${id}`, select: generationRequestFields });

  if (!getClaims()?.isAdmin) {
    params.set("owner_login", `eq.${getCurrentLogin()}`);
  }

  const res = await fetch(`${generationRequestsRoute}?${params}`, {
    headers: { Authorization: `Bearer ${getToken()}` },
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  const [generationRequest] = await res.json();

  return generationRequest;
};

export const deleteGenerationRequest = async (id) => {
  const params = new URLSearchParams({ id: `eq.${id}` });

  if (!getClaims()?.isAdmin) {
    params.set("owner_login", `eq.${getCurrentLogin()}`);
  }

  const res = await fetch(`${generationRequestsRoute}?${params}`, {
    method: "DELETE",
    headers: { Authorization: `Bearer ${getToken()}` },
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

const generationRequestPayload = ({ voice_id, text, reference_text, status, updated_at, finished_at }) => ({
  voice_id,
  text,
  reference_text,
  status,
  updated_at,
  finished_at,
});

export const addGenerationRequest = async (generationRequest) => {
  const ownerLogin = getCurrentLogin();

  if (!ownerLogin) {
    throw new Error("Не удалось определить пользователя");
  }

  const res = await fetch(generationRequestsRoute, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${getToken()}` },
    body: JSON.stringify({ ...generationRequestPayload(generationRequest), owner_login: ownerLogin }),
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

export const updateGenerationRequest = async (id, generationRequest) => {
  const params = new URLSearchParams({ id: `eq.${id}` });

  if (!getClaims()?.isAdmin) {
    params.set("owner_login", `eq.${getCurrentLogin()}`);
  }

  const res = await fetch(`${generationRequestsRoute}?${params}`, {
    method: "PATCH",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${getToken()}` },
    body: JSON.stringify(generationRequestPayload(generationRequest)),
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

export const validateGenerationRequestData = (generationRequest) => {
  const errors = {};

  if (!generationRequest.voice_id) {
    errors["voice_id"] = ["Голос должен быть выбран"];
  }

  if (!(generationRequest.text ?? "").trim()) {
    errors["text"] = ["Текст должен быть заполнен"];
  }

  if (!(generationRequest.reference_text ?? "").trim()) {
    errors["reference_text"] = ["Эталонный текст должен быть заполнен"];
  }

  if (!["processing", "completed", "failed"].includes(generationRequest.status)) {
    errors["status"] = ["Недопустимый статус запроса"];
  }

  return errors;
};
