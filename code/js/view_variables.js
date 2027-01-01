var completeList = [];
var lastFilter = '';

function selectTextField() {
	var filterText = document.getElementById('filter');
	var rows = document.getElementById('vars').children;
	for(var i = 0; i < rows.length; i++) {
		completeList[i] = rows[i];
	}
	filterText.focus();
	filterText.select();

	var lastSearch = getCookie(encodeURIComponent(filterText.getAttribute('data-search-cookie')));
	if(lastSearch) {
		filterText.value = lastSearch;
		updateSearch();
	}
}

function getCookie(cname) {
	var name = cname + '=';
	var cookies = document.cookie.split(';');
	for(var i = 0; i < cookies.length; i++) {
		var cookie = cookies[i];
		while(cookie.charAt(0) === ' ') {
			cookie = cookie.substring(1);
		}
		if(cookie.indexOf(name) === 0) {
			try {
				return decodeURIComponent(cookie.substring(name.length));
			} catch(error) {
				return '';
			}
		}
	}
	return '';
}

function updateSearch(force) {
	var filterText = document.getElementById('filter');
	var filter = filterText.value.toLowerCase();
	var vars = document.getElementById('vars');

	if(!force && filter === lastFilter) {
		// An event triggered an update but nothing has changed.
		return;
	} else if(!force && filter.indexOf(lastFilter) === 0) {
		// The new filter starts with the old filter, fast path by removing only.
		for(var i = vars.children.length - 1; i >= 0; i--) {
			var row = vars.children[i];
			if(row.innerText.toLowerCase().indexOf(filter) === -1) {
				vars.removeChild(row);
			}
		}
	} else {
		// Remove everything and put back what matches.
		while(vars.lastChild) {
			vars.removeChild(vars.lastChild);
		}
		for(var i = 0; i < completeList.length; i++) {
			var row = completeList[i];
			if(!filter || row.innerText.toLowerCase().indexOf(filter) !== -1) {
				vars.appendChild(row);
			}
		}
	}

	lastFilter = filter;
	document.cookie = encodeURIComponent(filterText.getAttribute('data-search-cookie')) + '=' + encodeURIComponent(filter);
}

function handleKeydown(event) {
	if(event.key === 'F5' || event.keyCode === 116) {
		document.getElementById('refresh_link').click();
		event.preventDefault ? event.preventDefault() : (event.returnValue = false);
		return false;
	}
	return true;
}

function hideDropdown() {
	var div = document.getElementById('vvDropdownDiv');
	var links = div.getElementsByTagName('a');
	for(var i = 0; i < links.length; i++) {
		links[i].style.display = 'none';
	}
	document.getElementById('vvDropdownInput').value = '';
}

function filterDropdown() {
	var input = document.getElementById('vvDropdownInput');
	var filter = input.value.toUpperCase();
	var div = document.getElementById('vvDropdownDiv');
	var links = div.getElementsByTagName('a');
	for(var i = 0; i < links.length; i++) {
		var label = links[i].textContent || links[i].innerText;
		if((!filter || links[i].hasAttribute('href')) && label.toUpperCase().indexOf(filter) > -1) {
			links[i].style.display = '';
		} else {
			links[i].style.display = 'none';
		}
	}
}

function closeDropdown(event, dropdown) {
	if(!dropdown.contains(event.relatedTarget)) {
		hideDropdown();
	}
}

function replace_span(what) {
	var separator = what.indexOf(':');
	if(separator < 1) {
		return;
	}
	var id = what.substring(0, separator);
	var span = document.getElementById(id);
	var variable = id.indexOf('vv-variable-') === 0;
	if(!span && variable) {
		for(var i = 0; i < completeList.length; i++) {
			var value = completeList[i].lastElementChild;
			if(value && value.id === id) {
				span = value;
				break;
			}
		}
	}
	if(span) {
		span.innerHTML = what.substring(separator + 1);
		if(variable && lastFilter) {
			updateSearch(true);
		}
	}
}
