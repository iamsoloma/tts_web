import "./styles.css";

const Label = ({ htmlFor, text, errorText }) => (
  <label className="label" htmlFor={htmlFor}>
    <span className="label-text">{text}</span>
    {errorText && <span className="label-error">* {errorText}</span>}
  </label>
);

export default Label;
