import { useEffect, useState } from "react";
import { Navigate, useLocation } from "react-router";

import { getMe } from "../utils/api/me.js";

const AdminRequired = ({ children }) => {
  const location = useLocation();
  const [me, setMe] = useState(undefined);

  useEffect(() => {
    getMe()
      .then(setMe)
      .catch(() => setMe(null));
  }, []);

  if (me === undefined) {
    return null;
  }

  if (me === null) {
    return <Navigate to="/login" replace state={{ from: location.pathname }} />;
  }

  return me.isAdmin ? children : <Navigate to="/403" replace />;
};

export default AdminRequired;
