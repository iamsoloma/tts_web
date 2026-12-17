import "../../components/EditPanel/styles.css";
import "../../components/SelectTable/styles.css";
import "./styles.css";

import { useCallback, useEffect, useState } from "react";

import Button from "../../components/Button/Button.jsx";
import Card from "../../components/Card/Card.jsx";
import Modal from "../../components/Modal/Modal.jsx";
import PageLayout from "../../components/PageLayout/PageLayout.jsx";
import StudentForm from "../../components/StudentForm/StudentForm.jsx";
import { addStudent, getStudents, validateStudentData } from "../../utils/api/students.js";
import { getAge } from "../../utils/date.js";
import EditStudent from "./EditStudent.jsx";
import StudentFilters from "./StudentFilters.jsx";

const pageSizes = [10, 20, 50];

// МЕНЯЕМ !
const columns = [
  { key: "full_name", title: "Имя" },
  { key: "birth_date", title: "Дата рождения" },
  { key: "age", title: "Возраст" },
  { key: "groups(name)", title: "Группа" },
  { key: "hobbies(name)", title: "Увлечение" },
  { key: "coursework", title: "Наименование дипломной работы" },
];

const IndexPage = () => {
  const [page, setPage] = useState(1);
  const [amount, setAmount] = useState(pageSizes[0]);
  const [sort, setSort] = useState({ field: "id", direction: "asc" });
  const [filters, setFilters] = useState({});
  const [studentList, setStudentList] = useState({ items: [], total: 0 });
  const [currentStudentId, setCurrentStudentId] = useState(null);
  const [isAddOpen, setIsAddOpen] = useState(false);
  const [newStudent, setNewStudent] = useState({});
  const [addErrors, setAddErrors] = useState({});
  const [addError, setAddError] = useState("");

  const openAddDialog = () => {
    setNewStudent({});
    setAddErrors({});
    setAddError("");
    setIsAddOpen(true);
  };

  const closeAddDialog = () => setIsAddOpen(false);

  const changeNewStudent = (key, value) => {
    setNewStudent((prev) => ({ ...prev, [key]: value }));
  };

  const saveNewStudent = () => {
    const validation = validateStudentData(newStudent);

    if (Object.keys(validation).length) {
      setAddErrors(validation);
      return;
    }

    setAddErrors({});
    setAddError("");
    addStudent(newStudent)
      .then(() => {
        closeAddDialog();
        updateStudentList();
      })
      .catch((e) => setAddError(e.message));
  };

  const updateStudentList = useCallback(() => {
    getStudents({ page, amount, sort, filters }).then((data) => {
      setStudentList(data);
      setCurrentStudentId((prev) => (data.items.some((s) => s.id === prev) ? prev : (data.items[0]?.id ?? null)));
    });
  }, [page, amount, sort, filters]);

  useEffect(() => {
    void updateStudentList();
  }, [updateStudentList]);

  const pages = Math.max(1, Math.ceil(studentList.total / amount));
  const pageNumbers = Array.from({ length: pages }, (_, i) => i + 1);

  const toggleSort = (field) => {
    setSort((prev) => ({ field, direction: prev.field === field && prev.direction === "asc" ? "desc" : "asc" }));
    setPage(1);
  };

  return (
    <>
      <PageLayout title="Список студентов группы">
        <div className="main-table">
          <Card>
            <div className="table-title">
              <h3>Список студентов курса</h3>
              <Button type="secondary" onClick={openAddDialog}>
                +
              </Button>
            </div>
            <StudentFilters
              onApply={(newFilters) => {
                setFilters(newFilters);
                setPage(1);
              }}
            />
            <table className="item-table">
              <thead>
                <tr>
                  {columns.map((col) => (
                    <th key={col.key} className="sortable" onClick={() => toggleSort(col.key)}>
                      {col.title} {sort.field === col.key && (sort.direction === "asc" ? "↑" : "↓")}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {studentList.items.map((st) => (
                  <tr
                    key={st.id}
                    onClick={() => setCurrentStudentId(st.id)}
                    className={st.id === currentStudentId ? "selected" : ""}
                  >
                    <td>{st.full_name}</td>
                    <td>{st.birth_date}</td>
                    <td>{getAge(st.birth_date)}</td>
                    <td>{st.groups.name}</td>
                    <td>{st.hobbies.name}</td>
                    <td>{st.coursework}</td>
                  </tr>
                ))}
              </tbody>
            </table>
            <div className="table-footer">
              <select
                value={amount}
                onChange={(e) => {
                  setAmount(Number(e.target.value));
                  setPage(1);
                }}
              >
                {pageSizes.map((size) => (
                  <option key={size} value={size}>
                    {size}
                  </option>
                ))}
              </select>
              <Button type="secondary" disabled={page === 1} onClick={() => setPage(page - 1)}>
                ‹
              </Button>
              {pageNumbers.map((n) => (
                <Button key={n} type={n === page ? "primary" : "secondary"} onClick={() => setPage(n)}>
                  {n}
                </Button>
              ))}
              <Button type="secondary" disabled={page === pages} onClick={() => setPage(page + 1)}>
                ›
              </Button>
            </div>
          </Card>
        </div>
        <EditStudent studentId={currentStudentId} onUpdate={updateStudentList} />
      </PageLayout>
      {isAddOpen && (
        <Modal title="Новый студент" onClose={closeAddDialog}>
          <StudentForm student={newStudent} errors={addErrors} onChange={changeNewStudent} />
          {addError && <p className="save-error">{addError}</p>}
          <div className="edit-buttons-section">
            <Button type="secondary" onClick={closeAddDialog}>
              Отмена
            </Button>
            <Button type="success" onClick={saveNewStudent}>
              Сохранить
            </Button>
          </div>
        </Modal>
      )}
    </>
  );
};

export default IndexPage;
