import { apiAddress, getToken } from "./api.js";

const dictionaryApi = (table) => {
  const route = `${apiAddress}/${table}`;

  const send = async (url, method = "GET", body) => {
    const res = await fetch(url, {
      method,
      headers: { "Content-Type": "application/json", Authorization: `Bearer ${getToken()}` },
      body: body && JSON.stringify(body),
    });

    if (!res.ok) {
      throw new Error((await res.json()).message);
    }

    return res;
  };

  return {
    list: async () => (await send(`${route}?order=name`)).json(),
    add: (record) => send(route, "POST", record),
    update: (id, changes) => send(`${route}?id=eq.${id}`, "PATCH", changes),
    remove: (id) => send(`${route}?id=eq.${id}`, "DELETE"),
  };
};

// МЕНЯЕМ !
/*export const groupsApi = dictionaryApi("groups");
export const hobbiesApi = dictionaryApi("hobbies");*/
export const modelsApi = dictionaryApi("models");
export const dictionaries = [
  /*{ key: "groups", title: "Группы", api: groupsApi },
  { key: "hobbies", title: "Увлечения", api: hobbiesApi },*/
  { key: "models", title: "Модели", api: modelsApi },
];
