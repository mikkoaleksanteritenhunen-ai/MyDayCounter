Name:           harbour-mydaycounter
Summary:        Personal counter for important dates
Version:        0.2.2
Release:        1
Group:          Applications
License:        BSD-3-Clause
Source0:        %{name}-%{version}.tar.bz2

BuildRequires:  pkgconfig(sailfishapp)
BuildRequires:  pkgconfig(Qt5Core)
BuildRequires:  pkgconfig(Qt5Qml)
BuildRequires:  pkgconfig(Qt5Quick)

Requires:       libsailfishapp
Requires:       sailfishsilica-qt5

%description
MyDays Counter helps users organize important dates into folders,
count down to future events and calculate the time elapsed since
meaningful dates.

The application supports optional event times, all-day events,
annually repeating events, customizable folder icons and emoji,
selectable home page events, application cover information and
local backup and restore.

Folders, events, settings and backups are stored locally on the
device. The application does not require calendar access,
calendar synchronization or an internet connection.

%prep
%setup -q -n %{name}-%{version}

%build
%qmake5
make %{?_smp_mflags}

%install
rm -rf %{buildroot}
make install INSTALL_ROOT=%{buildroot}

%files
%defattr(-,root,root,-)
%attr(0755,root,root) %{_bindir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/*/apps/%{name}.png
%{_datadir}/%{name}
