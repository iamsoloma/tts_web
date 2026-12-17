import { BrowserRouter, Route, Routes } from "react-router";

import AdminRequired from "./guards/AdminRequired.jsx";
import AuthRequired from "./guards/AuthRequired.jsx";
import AdministrationPage from "./pages/AdministrationPage/AdministrationPage.jsx";
import IndexPage from "./pages/IndexPage/IndexPage.jsx";
import LoginPage from "./pages/LoginPage/LoginPage.jsx";
import NoPermissionPage from "./pages/NoPermissionPage/NoPermissionPage.jsx";
import Page404 from "./pages/Page404/Page404.jsx";

function App() {
  return (
    <BrowserRouter>
      <Routes>
        <Route path="/login" element={<LoginPage />} />
        <Route path="/403" element={<NoPermissionPage />} />
        <Route
          path="/admin"
          element={
            <AdminRequired>
              <AdministrationPage />
            </AdminRequired>
          }
        />
        <Route
          path="/"
          element={
            <AuthRequired>
              <IndexPage />
            </AuthRequired>
          }
        />
        <Route path="*" element={<Page404 />} />
      </Routes>
    </BrowserRouter>
  );
}

export default App;
