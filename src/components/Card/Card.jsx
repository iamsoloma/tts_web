import "./styles.css";

const Card = ({ fillColor, children }) => {
  const defaultFillColor = "#ffffff";

  return (
    <div className="card" style={{ backgroundColor: fillColor || defaultFillColor }}>
      {children}
    </div>
  );
};

export default Card;
