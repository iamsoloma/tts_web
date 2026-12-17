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

export const removeToken = () => {
  localStorage.removeItem(tokenLocalStorageKey);
};
