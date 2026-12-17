import "./styles.css";

import Card from "../Card/Card.jsx";

const Footer = () => {
  return (
    <>
      <div className="footer-container">
        <Card>
          <h5>Автор работы студент</h5>
          <h5>Группы ЕТ-212</h5>
          <h5>Иванов Иван Иванович</h5>
        </Card>
      </div>
    </>
  );
};

export default Footer;
