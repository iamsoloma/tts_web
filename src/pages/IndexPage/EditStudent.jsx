import "./styles.css";

import { useEffect, useState } from "react";

// МЕНЯЕМ !
import EditPanel from "../../components/EditPanel/EditPanel.jsx";
import StudentForm from "../../components/StudentForm/StudentForm.jsx";
import { deleteStudent, getStudent, updateStudent, validateStudentData } from "../../utils/api/students.js";

const EditStudent = ({ studentId, onUpdate }) => {
  const [loaded, setLoaded] = useState({ id: null, student: null });
  const [errors, setErrors] = useState({});
  const [saveError, setSaveError] = useState("");

  useEffect(() => {
    if (!studentId) {
      return;
    }

    let actual = true;

    getStudent(studentId).then((data) => {
      if (actual) {
        setLoaded({ id: studentId, student: { ...data, group_id: data.groups.id, hobby_id: data.hobbies.id } });
        setErrors({});
      }
    });

    return () => {
      actual = false;
    };
  }, [studentId]);

  const currentStudent = loaded.id === studentId ? loaded.student : null;

  const changeStudent = (key, value) => {
    setLoaded((prev) => ({ ...prev, student: { ...prev.student, [key]: value } }));
  };

  const saveStudentHandler = () => {
    const validation = validateStudentData(currentStudent);

    if (Object.keys(validation).length) {
      setErrors(validation);
      return;
    }

    setErrors({});
    setSaveError("");
    updateStudent(currentStudent.id, currentStudent)
      .then(() => onUpdate())
      .catch((e) => setSaveError(e.message));
  };

  const deleteStudentHandler = async (id) => {
    setSaveError("");
    deleteStudent(id)
      .then((_) => onUpdate())
      .catch((e) => setSaveError(e.message));
  };

  return (
    <div className="edit-section">
      {currentStudent && (
        <EditPanel
          title="Редактирование записи"
          error={saveError}
          onSave={saveStudentHandler}
          onDelete={() => deleteStudentHandler(studentId)}
        >
          <StudentForm student={currentStudent} errors={errors} onChange={changeStudent} />
        </EditPanel>
      )}
    </div>
  );
};

export default EditStudent;
