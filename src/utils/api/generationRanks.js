import { apiAddress, getToken } from "./api.js";

const generationRanksRoute = apiAddress + "/generation_ranks";
const generationRankFields = "request_id,generation_id,rank,created_at";

export const getGenerationRanks = async ({
  page = 1,
  amount = 10,
  sort = { field: "rank", direction: "asc" },
  filters = {},
} = {}) => {
  const params = new URLSearchParams({
    select: generationRankFields,
    order: `${sort.field}.${sort.direction},request_id.asc,generation_id.asc`,
    limit: amount,
    offset: (page - 1) * amount,
  });

  if (filters.request_id) {
    params.set("request_id", `eq.${filters.request_id}`);
  }

  if (filters.generation_id) {
    params.set("generation_id", `eq.${filters.generation_id}`);
  }

  const res = await fetch(`${generationRanksRoute}?${params}`, {
    headers: { Authorization: `Bearer ${getToken()}`, Prefer: "count=exact" },
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  const total = Number(res.headers.get("Content-Range").split("/")[1]);

  return { items: await res.json(), total };
};

export const getGenerationRank = async (requestId, generationId) => {
  const params = new URLSearchParams({
    request_id: `eq.${requestId}`,
    generation_id: `eq.${generationId}`,
    select: generationRankFields,
  });

  const res = await fetch(`${generationRanksRoute}?${params}`, { headers: { Authorization: `Bearer ${getToken()}` } });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  const [generationRank] = await res.json();

  return generationRank;
};

export const deleteGenerationRank = async (requestId, generationId) => {
  const params = new URLSearchParams({ request_id: `eq.${requestId}`, generation_id: `eq.${generationId}` });

  const res = await fetch(`${generationRanksRoute}?${params}`, {
    method: "DELETE",
    headers: { Authorization: `Bearer ${getToken()}` },
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

const generationRankPayload = ({ request_id, generation_id, rank }) => ({ request_id, generation_id, rank });

export const addGenerationRank = async (generationRank) => {
  const res = await fetch(generationRanksRoute, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${getToken()}` },
    body: JSON.stringify(generationRankPayload(generationRank)),
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

export const updateGenerationRank = async (requestId, generationId, generationRank) => {
  const params = new URLSearchParams({ request_id: `eq.${requestId}`, generation_id: `eq.${generationId}` });

  const res = await fetch(`${generationRanksRoute}?${params}`, {
    method: "PATCH",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${getToken()}` },
    body: JSON.stringify({ rank: generationRank.rank }),
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

export const validateGenerationRankData = (generationRank) => {
  const errors = {};

  if (!generationRank.request_id) {
    errors["request_id"] = ["Запрос должен быть выбран"];
  }

  if (!generationRank.generation_id) {
    errors["generation_id"] = ["Генерация должна быть выбрана"];
  }

  if (
    !Number.isInteger(Number(generationRank.rank)) ||
    Number(generationRank.rank) < 1 ||
    Number(generationRank.rank) > 5
  ) {
    errors["rank"] = ["Ранг должен быть целым числом от 1 до 5"];
  }

  return errors;
};
