export const getAge = (birthDate) => {
  const [year, month, day] = birthDate.split("-").map(Number);
  const now = new Date();
  const birthdayThisYear = new Date(now.getFullYear(), month - 1, day);

  return now < birthdayThisYear ? now.getFullYear() - year - 1 : now.getFullYear() - year;
};
