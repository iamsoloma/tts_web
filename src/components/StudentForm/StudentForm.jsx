import { useEffect, useId, useState } from "react";

import { groupsApi, hobbiesApi } from "../../utils/api/dictionaries.js";
import Label from "../Label/Label.jsx";
// МЕНЯЕМ !
import "./styles.css";

const StudentForm = ({ student, errors = {}, onChange }) => {
  const [groups, setGroups] = useState([]);
  const [hobbies, setHobbies] = useState([]);
  const formId = useId();

  useEffect(() => {
    groupsApi.list().then(setGroups);
    hobbiesApi.list().then(setHobbies);
  }, []);

  const setField = (key) => (e) => onChange(key, e.target.value);
  const errorText = (key) => errors[key]?.join(" ");
  const fieldId = (key) => `${formId}-${key}`;

  return (
    <div className="student-form-container">
      <Label htmlFor={fieldId("full_name")} text="Имя" errorText={errorText("full_name")} />
      <input id={fieldId("full_name")} type="text" value={student.full_name ?? ""} onChange={setField("full_name")} />
      <Label htmlFor={fieldId("birth_date")} text="Дата рождения" errorText={errorText("birth_date")} />
      <input
        id={fieldId("birth_date")}
        type="date"
        value={student.birth_date ?? ""}
        onChange={setField("birth_date")}
      />
      <Label htmlFor={fieldId("group_id")} text="Группа" errorText={errorText("group_id")} />
      <select
        id={fieldId("group_id")}
        value={student.group_id ?? ""}
        onChange={(e) => onChange("group_id", Number(e.target.value))}
      >
        <option value="">Не выбрано</option>
        {groups.map((g) => (
          <option key={g.id} value={g.id}>
            {g.name}
          </option>
        ))}
      </select>
      <Label htmlFor={fieldId("hobby_id")} text="Увлечение" errorText={errorText("hobby_id")} />
      <select
        id={fieldId("hobby_id")}
        value={student.hobby_id ?? ""}
        onChange={(e) => onChange("hobby_id", Number(e.target.value))}
      >
        <option value="">Не выбрано</option>
        {hobbies.map((h) => (
          <option key={h.id} value={h.id}>
            {h.name}
          </option>
        ))}
      </select>
      <Label htmlFor={fieldId("coursework")} text="Наименование дипломной работы" errorText={errorText("coursework")} />
      <input
        id={fieldId("coursework")}
        type="text"
        value={student.coursework ?? ""}
        onChange={setField("coursework")}
      />
    </div>
  );
};

export default StudentForm;
