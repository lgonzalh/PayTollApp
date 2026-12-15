document.getElementById("execute-btn").addEventListener("click", async () => {
  const queryInput = document.getElementById("query-input").value.trim();
  const tableHead = document.getElementById("table-head");
  const tableBody = document.getElementById("table-body");

  tableHead.innerHTML = "";
  tableBody.innerHTML = "";

  if (!queryInput) {
    alert("Por favor, ingrese una consulta SQL.");
    return;
  }

  try {
    const responseData = await window.ptApi.ejecutarSql(queryInput);
    const data = Array.isArray(responseData) ? responseData : [];
    if (data.length > 0) {
      const headers = Object.keys(data[0]);
      const headerRow = headers.map((header) => `<th>${header}</th>`).join("");
      tableHead.innerHTML = `<tr>${headerRow}</tr>`;

      data.forEach((row) => {
        const rowHtml = headers.map((header) => `<td>${row[header] || ""}</td>`).join("");
        tableBody.innerHTML += `<tr>${rowHtml}</tr>`;
      });
      return;
    }

    tableBody.innerHTML = "<tr><td colspan='100%'>No se encontraron resultados.</td></tr>";
  } catch (error) {
    console.error("Error:", error);
    alert("Error al ejecutar la consulta. " + (error?.message || ""));
  }
});
  
