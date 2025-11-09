// Simple frontend data layer and UI logic for SampleApp
// This uses the same seed data inserted by DB.sql so you can preview locally without server.

const state = {
	categories: [
		{ CategoryId: 1, Name: 'Electronics', Description: 'Gadgets and devices' },
		{ CategoryId: 2, Name: 'Books', Description: 'Printed and electronic books' }
	],
	products: [
		{ ProductId: 1, CategoryId:1, Name: 'Sample Phone', Description: 'A sample smartphone', Price: 399.99, Stock: 25, IsActive:1 },
		{ ProductId: 2, CategoryId:2, Name: 'Sample Book', Description: 'A sample book title', Price: 19.99, Stock: 100, IsActive:1 }
	],
	users: [
		{ UserId:1, Username:'admin', Email:'admin@example.com', FullName:'Administrator', IsActive:1 }
	],
	orders: [
		{ OrderId:1, UserId:1, OrderDate: new Date().toISOString(), Status:'New', Items:[{ProductId:1, Quantity:1, UnitPrice:399.99}]} 
	],
	nextIds: { product:3, category:3, user:2, order:2 }
};

// Helper: find category name
function categoryName(id){
	const c = state.categories.find(x=>x.CategoryId===id);
	return c ? c.Name : '';
}

// Render functions
function renderProducts(){
	const tbody = document.getElementById('productsBody');
	if(!tbody) return;
	tbody.innerHTML = '';
	state.products.forEach(p=>{
		const tr = document.createElement('tr');
		tr.innerHTML = `<td>${p.ProductId}</td><td>${escapeHtml(p.Name)}</td><td>${escapeHtml(categoryName(p.CategoryId))}</td><td>$${p.Price.toFixed(2)}</td><td>${p.Stock}</td>`;
		tbody.appendChild(tr);
	});
}

function renderCategories(){
	const list = document.getElementById('categoriesList');
	if(!list) return;
	list.innerHTML = '';
	state.categories.forEach(c=>{
		const li = document.createElement('li');
		li.textContent = `${c.CategoryId} — ${c.Name} (${c.Description || ''})`;
		list.appendChild(li);
	});
}

function renderUsers(){
	const tbody = document.getElementById('usersBody');
	if(!tbody) return;
	tbody.innerHTML = '';
	state.users.forEach(u=>{
		const tr = document.createElement('tr');
		tr.innerHTML = `<td>${u.UserId}</td><td>${escapeHtml(u.Username)}</td><td>${escapeHtml(u.Email)}</td><td>${escapeHtml(u.FullName||'')}</td><td>${u.IsActive? 'Yes':'No'}</td>`;
		tbody.appendChild(tr);
	});
}

function renderOrders(){
	const tbody = document.getElementById('ordersBody');
	if(!tbody) return;
	tbody.innerHTML = '';
	state.orders.forEach(o=>{
		const user = state.users.find(u=>u.UserId===o.UserId);
		const itemsSummary = o.Items.map(i=>{
			const p = state.products.find(x=>x.ProductId===i.ProductId);
			return `${i.Quantity}×${p?p.Name:'?'} ($${i.UnitPrice.toFixed(2)})`;
		}).join('; ');
		const tr = document.createElement('tr');
		tr.innerHTML = `<td>${o.OrderId}</td><td>${escapeHtml(user?user.Username:'')}</td><td>${new Date(o.OrderDate).toLocaleString()}</td><td>${escapeHtml(o.Status)}</td><td>${escapeHtml(itemsSummary)}</td>`;
		tbody.appendChild(tr);
	});
}

// Small helper to escape HTML
function escapeHtml(s){
	if(!s && s!==0) return '';
	return String(s).replace(/[&<>\"']/g, function(m){return {'&':'&amp;','<':'&lt;','>':'&gt;','\"':'&quot;',"'":"&#39;"}[m];});
}

// UI wiring
function wireUi(){
	// tabs
	document.querySelectorAll('.tab-btn').forEach(btn=>{
		btn.addEventListener('click', ()=>{
			document.querySelectorAll('.tab-btn').forEach(b=>b.classList.remove('active'));
			btn.classList.add('active');
			const tab = btn.getAttribute('data-tab');
			document.querySelectorAll('.tab-panel').forEach(panel=>panel.classList.add('hidden'));
			const panel = document.getElementById(tab);
			if(panel) panel.classList.remove('hidden');
		});
	});

	// products actions
	const refreshBtn = document.getElementById('refreshProducts');
	if(refreshBtn) refreshBtn.addEventListener('click', ()=>{ renderProducts(); });
	const showAdd = document.getElementById('showAddProduct');
	if(showAdd) showAdd.addEventListener('click', ()=>{
		const form = document.getElementById('addProductForm');
		if(form) form.classList.remove('hidden');
		populateCategorySelect();
	});
	const cancelBtn = document.getElementById('cancelAddProduct');
	if(cancelBtn) cancelBtn.addEventListener('click', ()=>{
		const form = document.getElementById('addProductForm');
		if(form) form.classList.add('hidden');
	});
	const addBtn = document.getElementById('addProduct');
	if(addBtn) addBtn.addEventListener('click', ()=>{
		const nameEl = document.getElementById('productName');
		const priceEl = document.getElementById('productPrice');
		const stockEl = document.getElementById('productStock');
		const catEl = document.getElementById('productCategory');
		const name = nameEl ? nameEl.value.trim() : '';
		const price = priceEl ? parseFloat(priceEl.value) || 0 : 0;
		const stock = stockEl ? parseInt(stockEl.value) || 0 : 0;
		const cat = catEl ? parseInt(catEl.value) || null : null;
		if(!name){ alert('Name required'); return; }
		const newId = state.nextIds.product++;
		state.products.push({ ProductId:newId, CategoryId:cat, Name:name, Description:'', Price:price, Stock:stock, IsActive:1 });
		renderProducts();
		const form = document.getElementById('addProductForm'); if(form) form.classList.add('hidden');
		if(nameEl) nameEl.value = '';
		if(priceEl) priceEl.value = '';
		if(stockEl) stockEl.value = '';
	});
}

function populateCategorySelect(){
	const sel = document.getElementById('productCategory');
	if(!sel) return;
	sel.innerHTML = '<option value="">-- None --</option>';
	state.categories.forEach(c=>{
		const opt = document.createElement('option');
		opt.value = c.CategoryId; opt.textContent = c.Name; sel.appendChild(opt);
	});
}

// initial render
function init(){
	wireUi();
	renderProducts();
	renderCategories();
	renderUsers();
	renderOrders();
}

window.addEventListener('DOMContentLoaded', init);
