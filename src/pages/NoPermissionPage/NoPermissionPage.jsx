import "./styles.css";

const NoPermissionPage = () => {
  return (
    <>
      <div className="no-permission">
        <h1>Ошибка 403</h1>
        <h2>У вас нет прав на просмотр этой страницы</h2>
        <h3>
          <a href="/">Вернуться на главную</a>
        </h3>
      </div>
    </>
  );
};

export default NoPermissionPage;
