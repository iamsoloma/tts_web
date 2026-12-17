import { getAge } from "../date.js";
import { apiAddress, getToken } from "./api.js";

const studentsRoute = apiAddress + "/students";
const studentFields = "id,full_name,birth_date,coursework,groups(id,name),hobbies(id,name)";

export const getStudents = async ({
  page = 1,
  amount = 10,
  sort = { field: "id", direction: "asc" },
  filters = {},
} = {}) => {
  // возраст растёт при убывании даты рождения, поэтому для age направление переворачивается
  const field = sort.field === "age" ? "birth_date" : sort.field;
  const direction = sort.field === "age" ? { asc: "desc", desc: "asc" }[sort.direction] : sort.direction;

  const params = new URLSearchParams({
    select: studentFields,
    order: `${field}.${direction},id.asc`,
    limit: amount,
    offset: (page - 1) * amount,
  });

  if (filters.name) {
    params.set("full_name", `ilike.*${filters.name}*`);
  }

  if (filters.group) {
    params.set("group_id", `eq.${filters.group}`);
  }

  if (filters.coursework) {
    params.set("coursework", `ilike.*${filters.coursework}*`);
  }

  const res = await fetch(`${studentsRoute}?${params}`, {
    headers: { Authorization: `Bearer ${getToken()}`, Prefer: "count=exact" },
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  const total = Number(res.headers.get("Content-Range").split("/")[1]);

  return { items: await res.json(), total };
};

export const getStudent = async (id) => {
  const params = new URLSearchParams({ id: `eq.${id}`, select: studentFields });

  const res = await fetch(`${studentsRoute}?${params}`, { headers: { Authorization: `Bearer ${getToken()}` } });

  if (!res.ok) {
    throw new Error(await res.text());
  }

  const [student] = await res.json();

  return student;
};

export const deleteStudent = async (id) => {
  const res = await fetch(`${studentsRoute}?id=eq.${id}`, {
    method: "DELETE",
    headers: { Authorization: `Bearer ${getToken()}` },
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

// в INSERT/PATCH уходят только реальные колонки: черновик из формы содержит id и вложенные groups/hobbies
const studentPayload = ({ full_name, birth_date, group_id, hobby_id, coursework }) => ({
  full_name,
  birth_date,
  group_id,
  hobby_id,
  coursework,
});

export const addStudent = async (student) => {
  const res = await fetch(studentsRoute, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${getToken()}` },
    body: JSON.stringify(studentPayload(student)),
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

export const updateStudent = async (id, student) => {
  const res = await fetch(`${studentsRoute}?id=eq.${id}`, {
    method: "PATCH",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${getToken()}` },
    body: JSON.stringify(studentPayload(student)),
  });

  if (!res.ok) {
    throw new Error(await res.text());
  }
};

export const validateStudentData = (student) => {
  const errors = {};
  const fullName = (student.full_name ?? "").trim();
  const birthDate = student.birth_date;
  const coursework = (student.coursework ?? "").trim();
  const date = new Date(birthDate);
  const isDateValid = birthDate && !Number.isNaN(date.getTime()) && date.toISOString().slice(0, 10) === birthDate;

  if (!fullName) {
    errors["full_name"] = ["Полное имя должно быть заполнено"];
  } else if (fullName.split(/\s+/).length < 2 || fullName.split(/\s+/).length > 3) {
    errors["full_name"] = ["Полное имя должно содержать имя, фамилию и отчество (при наличии)"];
  } else if (fullName.length > 128) {
    errors["full_name"] = ["Полное имя слишком большое (>128)"];
  }

  if (!isDateValid) {
    errors["birth_date"] = ["Дата рождения должна быть заполнена"];
  } else if (getAge(birthDate) < 0) {
    errors["birth_date"] = ["Дата рождения не может быть в будущем"];
  }

  if (!student.group_id) {
    errors["group_id"] = ["Группа должна быть выбрана"];
  }

  if (!student.hobby_id) {
    errors["hobby_id"] = ["Увлечение должно быть выбрано"];
  }

  if (!coursework) {
    errors["coursework"] = ["Наименование дипломной работы должно быть заполнено"];
  } else if (coursework.length > 128) {
    errors["coursework"] = ["Наименование дипломной работы слишком большое (>128)"];
  }

  return errors;
};
