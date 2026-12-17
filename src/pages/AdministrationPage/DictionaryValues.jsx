import "../../components/EditPanel/styles.css";

import { useState } from "react";

import Button from "../../components/Button/Button.jsx";
import Card from "../../components/Card/Card.jsx";
import Label from "../../components/Label/Label.jsx";
import Modal from "../../components/Modal/Modal.jsx";
import SelectTable from "../../components/SelectTable/SelectTable.jsx";

const DictionaryValues = ({ dictionary, items, currentId, onSelect, onAdd }) => {
  const [isAddOpen, setIsAddOpen] = useState(false);
  const [newName, setNewName] = useState("");
  const [nameError, setNameError] = useState("");
  const [addError, setAddError] = useState("");

  const openAddDialog = () => {
    setNewName("");
    setNameError("");
    setAddError("");
    setIsAddOpen(true);
  };

  const closeAddDialog = () => setIsAddOpen(false);

  const saveNewValue = () => {
    const name = newName.trim();

    if (!name) {
      setNameError("Название должно быть заполнено");
      return;
    }

    setNameError("");
    setAddError("");
    onAdd(name)
      .then(() => closeAddDialog())
      .catch((e) => setAddError(e.message));
  };

  return (
    <Card>
      <div className="table-title">
        <h3>{dictionary.title}</h3>
        <Button type="secondary" onClick={openAddDialog}>
          +
        </Button>
      </div>
      <SelectTable
        title="Название"
        items={items.map(({ id, name }) => ({ id, label: name }))}
        currentId={currentId}
        onSelect={onSelect}
      />
      {isAddOpen && (
        <Modal title="Новое значение" onClose={closeAddDialog}>
          <Label htmlFor="new-dictionary-name" text="Название" errorText={nameError} />
          <input id="new-dictionary-name" value={newName} maxLength={64} onChange={(e) => setNewName(e.target.value)} />
          {addError && <p className="save-error">{addError}</p>}
          <div className="edit-buttons-section">
            <Button type="secondary" onClick={closeAddDialog}>
              Отмена
            </Button>
            <Button type="success" onClick={saveNewValue}>
              Сохранить
            </Button>
          </div>
        </Modal>
      )}
    </Card>
  );
};

export default DictionaryValues;
