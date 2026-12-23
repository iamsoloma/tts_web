export const apiAddress = "http://127.0.0.1:3000";
const apiLoginRoute = apiAddress + "/rpc/login";
const tokenLocalStorageKey = "token";

export const sendAuth = async (username, password) => {
  const response = await fetch(apiLoginRoute, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ username, password }),
  });

  if (!response.ok) {
    const data = await response.json();

    throw { statusCode: response.status, message: data.message };
  }

  return await response.json();
};

export const getToken = () => {
  return localStorage.getItem(tokenLocalStorageKey);
};

export const getClaims = () => {
  const token = getToken();

  if (!token) {
    return null;
  }

  try {
    const payload = token.split(".")[1];
    const base64 = payload.replace(/-/g, "+").replace(/_/g, "/");
    const padded = base64.padEnd(Math.ceil(base64.length / 4) * 4, "=");
    return JSON.parse(atob(padded));
  } catch {
    return null;
  }
};

export const getCurrentLogin = () => getClaims()?.login ?? null;

export const isAdmin = () => getClaims()?.isAdmin === true;

export const removeToken = () => {
  localStorage.removeItem(tokenLocalStorageKey);
};
