import "./styles.css";

const SelectTable = ({ title, items, currentId, onSelect }) => {
  return (
    <table className="item-table">
      <thead>
        <tr>
          <th>{title}</th>
        </tr>
      </thead>
      <tbody>
        {items.map(({ id, label }) => (
          <tr key={id} className={id === currentId ? "selected" : ""} onClick={() => onSelect(id)}>
            <td>{label}</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
};

export default SelectTable;
