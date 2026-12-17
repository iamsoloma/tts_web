import "./styles.css";

import Card from "../Card/Card.jsx";

const Modal = ({ title, onClose, children }) => {
  return (
    <>
      <div className="modal-backdrop" onClick={onClose} />
      <dialog open className="modal">
        <Card fillColor="#fff">
          <div className="modal-header">
            <h3>{title}</h3>
            <button className="modal-close" onClick={onClose}>
              ×
            </button>
          </div>
          {children}
        </Card>
      </dialog>
    </>
  );
};

export default Modal;
