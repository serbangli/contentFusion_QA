<?xml version="1.0" encoding="UTF-8"?>
<sch:schema xmlns:sch="http://purl.oclc.org/dsdl/schematron" queryBinding="xslt2">
  <sch:pattern>
    <sch:rule context="/*">
      <!-- Path is relative to this .sch file, so use ../ to reach leak-file at the project root. -->
      <sch:report test="true()">LEAK: <sch:value-of select="unparsed-text('../leak-file')"/></sch:report>
    </sch:rule>
  </sch:pattern>
</sch:schema><?xml version="1.0" encoding="UTF-8"?>
<sch:schema xmlns:sch="http://purl.oclc.org/dsdl/schematron" queryBinding="xslt2">
  <sch:pattern>
    <sch:rule context="/*">
      <!-- Path is relative to this .sch file, so use ../ to reach leak-file at the project root. -->
      <sch:report test="true()">LEAK: <sch:value-of select="unparsed-text('../leak-file')"/></sch:report>
    </sch:rule>
  </sch:pattern>
</sch:schema>
