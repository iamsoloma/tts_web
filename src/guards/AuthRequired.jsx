import { useEffect, useState } from "react";
import { Navigate, useLocation } from "react-router";

import { checkToken } from "../utils/api/me.js";

const AuthRequired = ({ children }) => {
  const location = useLocation();
  const [allowed, setAllowed] = useState(undefined);

  useEffect(() => {
    checkToken()
      .then((p) => setAllowed(p))
      .catch(() => setAllowed(false));
  }, []);

  if (allowed === undefined) {
    return null;
  }

  return allowed ? children : <Navigate to="/login" replace state={{ from: location.pathname }} />;
};

export default AuthRequired;
