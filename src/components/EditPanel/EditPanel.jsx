import "./styles.css";

import Button from "../Button/Button.jsx";
import Card from "../Card/Card.jsx";

const EditPanel = ({ title, error, onSave, onDelete, children }) => {
  return (
    <Card>
      <div className="edit-title">
        <h3>{title}</h3>
      </div>
      {children}
      {error && <p className="save-error">{error}</p>}
      <div className="edit-buttons-section">
        <div className="save-button">
          <Button type="success" onClick={onSave}>
            Сохранить
          </Button>
        </div>
        <div className="delete-button">
          <Button type="danger" onClick={onDelete}>
            Удалить
          </Button>
        </div>
      </div>
    </Card>
  );
};

export default EditPanel;
