import { useState } from "react";

import EditPanel from "../../components/EditPanel/EditPanel.jsx";
import Label from "../../components/Label/Label.jsx";

const EditDictionaryValue = ({ item, api, onUpdate }) => {
  const [name, setName] = useState(item.name);
  const [nameError, setNameError] = useState("");
  const [saveError, setSaveError] = useState("");

  const save = () => {
    const next = name.trim();

    if (!next) {
      setNameError("Название должно быть заполнено");
      return;
    }

    setNameError("");
    setSaveError("");
    api
      .update(item.id, { name: next })
      .then(onUpdate)
      .catch((e) => setSaveError(e.message));
  };

  const remove = () => {
    setSaveError("");
    api
      .remove(item.id)
      .then(onUpdate)
      .catch((e) => setSaveError(e.message));
  };

  return (
    <EditPanel title="Редактирование записи" error={saveError} onSave={save} onDelete={remove}>
      <Label htmlFor="dictionary-name" text="Название" errorText={nameError} />
      <input id="dictionary-name" value={name} maxLength={64} onChange={(e) => setName(e.target.value)} />
    </EditPanel>
  );
};

export default EditDictionaryValue;
