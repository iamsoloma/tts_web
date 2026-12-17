import "./styles.css";

import Footer from "../Footer/Footer.jsx";
import Header from "../Header/Header.jsx";

const PageLayout = ({ title, children }) => (
  <div className="page">
    <Header title={title} />
    <main className="main-container">{children}</main>
    <Footer />
  </div>
);

export default PageLayout;
