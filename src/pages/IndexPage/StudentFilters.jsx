import { useEffect, useState } from "react";

import "./styles.css";

// МЕНЯЕМ !
import Button from "../../components/Button/Button.jsx";
import { groupsApi } from "../../utils/api/dictionaries.js";

const emptyFilters = { name: "", group: "", coursework: "" };

const StudentFilters = ({ onApply }) => {
  const [groups, setGroups] = useState([]);
  const [draft, setDraft] = useState(emptyFilters);

  useEffect(() => {
    groupsApi.list().then(setGroups);
  }, []);

  const setField = (field) => (e) => setDraft((prev) => ({ ...prev, [field]: e.target.value }));

  return (
    <div className="table-filters">
      <div className="table-inputs">
        <div className="name-search">
          <input placeholder="Имя" value={draft.name} onChange={setField("name")} />
        </div>
        <div className="group-select">
          <select value={draft.group} onChange={setField("group")}>
            <option value="">Все группы</option>
            {groups.map((g) => (
              <option key={g.id} value={g.id}>
                {g.name}
              </option>
            ))}
          </select>
        </div>
        <div className="coursework-search">
          <input
            placeholder="Наименование дипломной работы"
            value={draft.coursework}
            onChange={setField("coursework")}
          />
        </div>
      </div>
      <Button type="secondary" onClick={() => onApply(draft)}>
        Применить фильтры
      </Button>
    </div>
  );
};

export default StudentFilters;
