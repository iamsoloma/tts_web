import "./styles.css";

const validButtonTypes = ["primary", "danger", "success", "warning", "secondary"];

const Button = ({ type, children, onClick, disabled }) => {
  let typeSelected = type;

  if (!validButtonTypes.includes(type)) {
    typeSelected = validButtonTypes[0];
  }

  return (
    <>
      <button
        type="submit"
        className={`base-button ${typeSelected}`}
        onClick={() => {
          onClick?.();
        }}
        disabled={disabled}
      >
        {children}
      </button>
    </>
  );
};

export default Button;
