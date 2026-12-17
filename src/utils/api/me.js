import { apiAddress, getToken, removeToken } from "./api.js";

const meRoute = apiAddress + "/rpc/me";

export const getMe = async () => {
  const res = await fetch(meRoute, { method: "POST", headers: { Authorization: `Bearer ${getToken()}` } });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  return res.json();
};

export const checkToken = async () => {
  const res = await fetch(meRoute, { method: "POST", headers: { Authorization: `Bearer ${getToken()}` } });

  if (!res.ok) {
    removeToken();
  }

  return res.ok;
};
