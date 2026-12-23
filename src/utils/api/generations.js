import { apiAddress, getToken } from "./api.js";

const generationsRoute = apiAddress + "/generations";
const modelsRoute = apiAddress + "/models";
const generationFields =
  "id,request_id,model_id,status,inference_call_id,audio_object_key,inference_seconds,audio_duration_seconds,gpu_model,gpu_peak_memory_allocated_bytes,gpu_peak_memory_reserved_bytes,error,created_at,finished_at";

const withModelNames = async (generations) => {
  const modelIds = [...new Set(generations.map((generation) => generation.model_id).filter(Boolean))];

  if (!modelIds.length) {
    return generations;
  }

  const params = new URLSearchParams({ select: "id,name", id: `in.(${modelIds.join(",")})` });
  const res = await fetch(`${modelsRoute}?${params}`, { headers: { Authorization: `Bearer ${getToken()}` } });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  const models = await res.json();
  const modelNamesById = new Map(models.map((model) => [model.id, model.name]));

  return generations.map((generation) => ({
    ...generation,
    model_name: modelNamesById.get(generation.model_id) ?? null,
  }));
};

export const getGenerations = async ({
  page = 1,
  amount = 10,
  sort = { field: "id", direction: "asc" },
  filters = {},
} = {}) => {
  const params = new URLSearchParams({
    select: generationFields,
    order: `${sort.field}.${sort.direction},id.asc`,
    limit: amount,
    offset: (page - 1) * amount,
  });

  if (filters.request_id) {
    params.set("request_id", `eq.${filters.request_id}`);
  }

  if (filters.model_id) {
    params.set("model_id", `eq.${filters.model_id}`);
  }

  if (filters.status) {
    params.set("status", `eq.${filters.status}`);
  }

  const res = await fetch(`${generationsRoute}?${params}`, {
    headers: { Authorization: `Bearer ${getToken()}`, Prefer: "count=exact" },
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  const total = Number(res.headers.get("Content-Range").split("/")[1]);

  return { items: await withModelNames(await res.json()), total };
};

export const getAllGenerations = async () => {
  const amount = 1000;

  const fetchBatch = async (page, generations = []) => {
    const result = await getGenerations({ page, amount });
    const allGenerations = [...generations, ...result.items];

    if (!result.items.length && allGenerations.length < result.total) {
      throw new Error("Не удалось загрузить все генерации");
    }

    if (allGenerations.length < result.total) {
      return fetchBatch(page + 1, allGenerations);
    }

    return allGenerations;
  };

  return fetchBatch(1);
};

export const getModels = async () => {
  const params = new URLSearchParams({ select: "id,name", order: "name.asc" });
  const res = await fetch(`${modelsRoute}?${params}`, { headers: { Authorization: `Bearer ${getToken()}` } });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  return res.json();
};

export const getGenerationsForRequests = async (requestIds, filters = {}) => {
  if (!requestIds.length) {
    return [];
  }

  const amount = 1000;
  const params = new URLSearchParams({
    select: generationFields,
    request_id: `in.(${requestIds.join(",")})`,
    order: "request_id.asc,created_at.asc,id.asc",
    limit: amount,
  });

  if (filters.status) {
    params.set("status", `eq.${filters.status}`);
  }

  const generations = [];

  const fetchBatch = async (offset) => {
    params.set("offset", offset);
    const res = await fetch(`${generationsRoute}?${params}`, {
      headers: { Authorization: `Bearer ${getToken()}`, Prefer: "count=exact" },
    });

    if (!res.ok) {
      throw new Error(await res.text());
    }

    const batch = await res.json();
    generations.push(...batch);
    const total = Number(res.headers.get("Content-Range")?.split("/")[1]);

    if (!Number.isFinite(total)) {
      throw new Error("Не удалось определить общее количество генераций");
    }

    if (offset + batch.length >= total) {
      return generations;
    }

    if (!batch.length) {
      throw new Error("Не удалось загрузить все генерации");
    }

    return fetchBatch(offset + batch.length);
  };

  return withModelNames(await fetchBatch(0));
};

export const getGeneration = async (id) => {
  const params = new URLSearchParams({ id: `eq.${id}`, select: generationFields });

  const res = await fetch(`${generationsRoute}?${params}`, { headers: { Authorization: `Bearer ${getToken()}` } });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  const [generation] = await withModelNames(await res.json());

  return generation;
};

export const deleteGeneration = async (id) => {
  const res = await fetch(`${generationsRoute}?id=eq.${id}`, {
    method: "DELETE",
    headers: { Authorization: `Bearer ${getToken()}` },
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

const generationPayload = ({
  request_id,
  model_id,
  status,
  inference_call_id,
  audio_object_key,
  inference_seconds,
  audio_duration_seconds,
  gpu_model,
  gpu_peak_memory_allocated_bytes,
  gpu_peak_memory_reserved_bytes,
  error,
  finished_at,
}) => ({
  request_id,
  model_id,
  status,
  inference_call_id,
  audio_object_key,
  inference_seconds,
  audio_duration_seconds,
  gpu_model,
  gpu_peak_memory_allocated_bytes,
  gpu_peak_memory_reserved_bytes,
  error,
  finished_at,
});

export const addGeneration = async (generation) => {
  const res = await fetch(generationsRoute, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${getToken()}` },
    body: JSON.stringify(generationPayload(generation)),
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

export const updateGeneration = async (id, generation) => {
  const res = await fetch(`${generationsRoute}?id=eq.${id}`, {
    method: "PATCH",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${getToken()}` },
    body: JSON.stringify(generationPayload(generation)),
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

export const validateGenerationData = (generation) => {
  const errors = {};

  if (!generation.request_id) {
    errors["request_id"] = ["Запрос должен быть выбран"];
  }

  if (!generation.model_id) {
    errors["model_id"] = ["Модель должна быть выбрана"];
  }

  if (!["queued", "running", "completed", "failed"].includes(generation.status)) {
    errors["status"] = ["Недопустимый статус генерации"];
  }

  return errors;
};
